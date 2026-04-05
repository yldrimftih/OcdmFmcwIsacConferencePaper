import os
import re
import time
from TexSoup import TexSoup
from PIL import Image
from google import genai 

class AcademicCICD:
    def __init__(self, tex_file_path, gemini_api_key):
        print("🚀 Starting Academic CI/CD Pipeline...\n")
        self.tex_file_path = tex_file_path
        self.base_dir = os.path.dirname(tex_file_path)
        
        # Read the LaTeX file
        with open(tex_file_path, 'r', encoding='utf-8') as f:
            self.tex_content = f.read()
        
        # Parse the document with TexSoup
        self.soup = TexSoup(self.tex_content)
        
        # Initialize the new Google GenAI Client
        self.client = genai.Client(api_key=gemini_api_key)

        # List to hold the report data
        self.report_data = []

    # ADDED SECTION: Converts Markdown format to flawless LaTeX format
    def format_for_latex(self, text):
        """Makes LLM outputs compilable in LaTeX, with working equations and proper text wrapping"""
        lines = text.split('\n')
        cleaned_lines = []
        
        for line in lines:
            # 1. Escape LaTeX special characters (%, &, #)
            line = line.replace('%', '\\%').replace('&', '\\&').replace('#', '\\#')
            
            # 2. Escape underscores (_) outside math blocks (prevents Missing $ error)
            # Regex: Only if there is an even number of $ signs to its right (meaning it's outside), turn _ into \_
            line = re.sub(r'_(?=(?:[^$]*\$[^$]*\$)*[^$]*$)', r'\_', line)
            
            # 3. Convert Markdown bold text (**) to LaTeX format
            line = re.sub(r'\*\*(.*?)\*\*', r'\\textbf{\1}', line)
            
            # 4. Convert Markdown headers (###) to bold text
            line = re.sub(r'^###\s+(.*)', r'\\textbf{\1}', line)
            
            # 5. Convert Markdown lists (- or *) to LaTeX \textbullet
            if line.strip().startswith('- ') or line.strip().startswith('* '):
                line = '\\textbullet~ ' + line.strip()[2:]
                
            cleaned_lines.append(line)
            
        # Combine each line as a new paragraph (\n\n) to prevent end-of-page overflows
        return '\n\n'.join(cleaned_lines)

    def add_to_report(self, title, content):
        """Cleans and saves the outputs for the LaTeX report"""
        clean_content = content.replace('✅', '[OK] ').replace('❌', '[ERROR] ').replace('⚠️', '[WARNING] ').replace('ℹ️', '[INFO] ').replace('🔍', '[ANALYSIS] ').replace('⏳', '[PROCESS] ')
        
        # Make the content compilable for LaTeX
        formatted_content = self.format_for_latex(clean_content)
        self.report_data.append((title, formatted_content))

    def check_grammar(self):
        """Step 1: Grammar, typo, and style check (with LLM)"""
        print("--- 1. Grammar and Style Check (LLM Supported) ---")
        log_str = "" 
        text_nodes = list(self.soup.text)
        full_text = " ".join(text_nodes)
        
        prompt = f"""
        You are a professional academic editor whose native language is English. 
        Identify the 5 MOST CRITICAL English grammar errors, typos, or informal usages in the following article text.
        If the text is near perfect, just write "✅ No grammar errors found."
        If you find errors, list each one in the following format:
        - Incorrect Usage: "..." -> Suggestion: "..." (Reason: ...)
        
        Text:
        {full_text}
        """
        
        try:
            response = self.client.models.generate_content(
                model='gemini-2.5-flash',
                contents=prompt
            )
            print(response.text.strip())
            log_str += response.text.strip() + "\n"
        except Exception as e:
            print(f"❌ Grammar API Error: {e}")
            log_str += f"❌ Grammar API Error: {e}\n" 
            
        self.add_to_report("1. Grammar and Style Check", log_str) 
        print("\n")

    def check_figures(self):
        """Step 2: Figure format, presence, and resolution check"""
        print("--- 2. Figure and Resolution Check ---")
        log_str = "" 
        figures = self.soup.find_all('includegraphics')
        
        if not figures:
            print("ℹ️ No figures found in the document.\n")
            log_str += "ℹ️ No figures found in the document.\n" 
            self.add_to_report("2. Figure and Resolution Check", log_str) 
            return

        for fig in figures:
            if not fig.expr.args:
                continue
            img_path = str(fig.expr.args[-1]).strip("{}")
            full_img_path = os.path.join(self.base_dir, img_path)
            
            if not os.path.exists(full_img_path):
                for ext in ['.png', '.jpg', '.jpeg', '.eps', '.pdf']:
                    if os.path.exists(full_img_path + ext):
                        full_img_path += ext
                        img_path += ext
                        break
            
            if not os.path.exists(full_img_path):
                print(f"❌ ERROR: File '{img_path}' not found in the directory!")
                log_str += f"❌ ERROR: File '{img_path}' not found in the directory!\n" 
                continue
            
            try:
                with Image.open(full_img_path) as img:
                    dpi = img.info.get('dpi')
                    format_type = img.format
                    
                    if dpi and dpi[0] < 300:
                        print(f"⚠️ WARNING: '{img_path}' resolution is low ({dpi[0]} DPI). It should be at least 300 DPI.")
                        log_str += f"⚠️ WARNING: '{img_path}' resolution is low ({dpi[0]} DPI). It should be at least 300 DPI.\n" 
                    else:
                        print(f"✅ FIGURE VALID: '{img_path}' (Format: {format_type})")
                        log_str += f"✅ FIGURE VALID: '{img_path}' (Format: {format_type})\n" 
            except Exception:
                print(f"✅ FIGURE VALID: '{img_path}' (Vector Format / Resolution independent)")
                log_str += f"✅ FIGURE VALID: '{img_path}' (Vector Format / Resolution independent)\n" 
                
        self.add_to_report("2. Figure and Resolution Check", log_str) 
        print("")

    def check_equations(self):
        """Step 3: BATCH semantic check of equation notations and parameter explanations with LLM"""
        print("--- 3. Equation and Parameter Analysis (LLM Supported) ---")
        log_str = "" 
        equations = self.soup.find_all('equation')
        
        if not equations:
            print("ℹ️ No equations found in the document.\n")
            log_str += "ℹ️ No equations found in the document.\n" 
            self.add_to_report("3. Equation and Parameter Analysis", log_str) 
            return
            
        print(f"⏳ Total {len(equations)} equations found. Sending to LLM at once...")
        
        eq_text_combined = ""
        for i, eq in enumerate(equations):
            eq_text_combined += f"\n--- Equation {i+1} ---\n{str(eq)}\n"

        prompt = f"""
        You are a highly critical academic advisor. Identify the mathematical variables (parameters) 
        used in the following LaTeX equations. Ignore mathematical operators (+, -, etc.) and constants.
        These parameters need to be explained by the author in the text of the article. 
        Give me a short list of variables that need to be explained sequentially FOR EACH EQUATION.
        
        List of Equations:
        {eq_text_combined}
        """
        
        try:
            response = self.client.models.generate_content(
                model='gemini-2.5-flash',
                contents=prompt
            )
            print("🔍 General Equation Analysis Report:")
            print(response.text.strip())
            log_str += response.text.strip() + "\n" 
            print("-" * 50)
            
        except Exception as e:
            print(f"❌ LLM API Error: {e}")
            log_str += f"❌ LLM API Error: {e}\n" 
            
        self.add_to_report("3. Equation and Parameter Analysis", log_str) 
        print("")

    def check_acronyms(self):
        """Step 4: Acronym format and repetition check"""
        print("--- 4. Acronym Check ---")
        log_str = "" 
        abstract_node = self.soup.find('abstract')
        abstract_text = " ".join(list(abstract_node.text)) if abstract_node else ""
        
        full_text = " ".join(list(self.soup.text))
        main_text = full_text.replace(abstract_text, "")
        
        pattern = r'(^|\.\s+)?([A-Za-z\s\-]{5,50})\s+\(([A-Z]{2,5})\)'
        defined_acronyms = set()
        issue_found = False
        
        for match in re.finditer(pattern, main_text):
            is_sentence_start = bool(match.group(1)) 
            definition = match.group(2).strip()      
            acronym = match.group(3)                 
            words = definition.split()
            
            if acronym in defined_acronyms:
                issue_found = True
                print(f"❌ ERROR: The acronym '{acronym}' has already been defined! You should not write its full form again.")
                log_str += f"❌ ERROR: The acronym '{acronym}' has already been defined! You should not write its full form again.\n" 
                continue
            
            defined_acronyms.add(acronym)
            capitalized_words_count = sum(1 for w in words if w[0].isupper())
            
            if is_sentence_start:
                if not words[0][0].isupper() or capitalized_words_count > 1:
                    issue_found = True
                    correct_format = definition.capitalize() 
                    print(f"⚠️ WARNING: The definition of '{acronym}' at the beginning of the sentence is incorrectly capitalized.")
                    print(f"    Should be: '{correct_format}'")
                    log_str += f"⚠️ WARNING: The definition of '{acronym}' at the beginning of the sentence is incorrectly capitalized.\n    Should be: '{correct_format}'\n" 
            else:
                if capitalized_words_count > 0:
                    issue_found = True
                    correct_format = definition.lower()
                    print(f"⚠️ WARNING: Unnecessary capitalization in the definition of '{acronym}' within the sentence.")
                    print(f"    Should be: '{correct_format}'")
                    log_str += f"⚠️ WARNING: Unnecessary capitalization in the definition of '{acronym}' within the sentence.\n    Should be: '{correct_format}'\n" 
                    
        if not issue_found:
            print("✅ Acronym usages comply with the rules.")
            log_str += "✅ Acronym usages comply with the rules.\n" 
            
        self.add_to_report("4. Acronym Check", log_str) 
        print("")

    def check_equation_introductions(self):
        """Step 5: Redundant reference check before equations"""
        print("--- 5. Equation Introduction and Citation Check ---")
        log_str = "" 
        pattern = r'([^%]{1,150})\s*\\begin\{(equation|align|gather|eqnarray)\*?\}'
        issue_found = False
        
        for i, match in enumerate(re.finditer(pattern, self.tex_content, re.DOTALL)):
            preceding_text = match.group(1).strip()
            tail = preceding_text[-80:].replace('\n', ' ')
            
            bad_patterns = [
                r'(given|shown|expressed|defined|calculated|written)\s+(in|by|as)?\s*(Eq\.|Equation|denklem)?\s*\(?~?\\ref\{[^}]+\}\)?\s*:?',
                r'(given|shown|expressed|defined|calculated|written)\s+(in|by|as)?\s*(Eq\.|Equation|denklem)?\s*\(\d+\)\s*:?'
            ]
            
            for bp in bad_patterns:
                if re.search(bp, tail, re.IGNORECASE):
                    issue_found = True
                    clean_tail = " ".join(tail.split())
                    if len(clean_tail) > 50: clean_tail = "..." + clean_tail[-50:]
                    print(f"❌ ERROR: Redundant reference detected before Equation {i+1}!")
                    print(f"    Sentence: '{clean_tail}' -> Just end it directly with '... is given by:'.")
                    log_str += f"❌ ERROR: Redundant reference detected before Equation {i+1}!\n    Sentence: '{clean_tail}' -> Just end it directly with '... is given by:'.\n" 
                    break 
                    
        if not issue_found:
            print("✅ Equation introductory sentences and references comply with the rules.")
            log_str += "✅ Equation introductory sentences and references comply with the rules.\n" 
            
        self.add_to_report("5. Equation Introduction and Citation Check", log_str) 
        print("")

    def check_hardcoded_refs(self):
        """Step 6: Hardcoded reference usage check"""
        print("--- 6. Hardcoded Reference Check ---")
        log_str = "" 
        pattern = r'(Figure|Fig\.|Table|Section|Eq\.)\s*\d+'
        matches = re.findall(pattern, self.tex_content)
        if matches:
            for m in set(matches):
                print(f"❌ ERROR: '{m}' is hardcoded! You should use the \\ref{{}} command.")
                log_str += f"❌ ERROR: '{m}' is hardcoded! You should use the \\ref{{}} command.\n" 
        else:
            print("✅ No hardcoded references found.")
            log_str += "✅ No hardcoded references found.\n" 
            
        self.add_to_report("6. Hardcoded Reference Check", log_str) 
        print("")

    def check_unreferenced_floats(self):
        """Step 7: Unreferenced figures and tables check"""
        print("--- 7. Unreferenced Figure and Table Check ---")
        log_str = "" 
        labels = []
        for label_node in self.soup.find_all('label'):
            if label_node.args:
                labels.append(str(label_node.args[0]).strip("{}"))
                
        refs = re.findall(r'\\ref\{([^}]+)\}', self.tex_content)
        
        issue_found = False
        for label in labels:
            if label not in refs:
                issue_found = True
                print(f"⚠️ WARNING: The object labeled '{label}' is never referenced in the text!")
                log_str += f"⚠️ WARNING: The object labeled '{label}' is never referenced in the text!\n" 
                
        if not issue_found:
            print("✅ All figures and tables are referenced in the text.")
            log_str += "✅ All figures and tables are referenced in the text.\n" 
            
        self.add_to_report("7. Unreferenced Figure and Table Check", log_str) 
        print("")

    def check_tilde_usage(self):
        """Step 8: Tilde (~) (Non-breaking space) usage check"""
        print("--- 8. Tilde (~) Usage Check ---")
        log_str = "" 
        pattern = r'(Figure|Fig\.|Table|Section|Eq\.)\s+(\\ref\{|\\cite\{)'
        matches = re.findall(pattern, self.tex_content)
        if matches:
            print(f"⚠️ WARNING: Missing '~' (tilde) before the reference command in {len(matches)} places in total.")
            print(f"    Example correction: Use 'Figure~\\ref{{...}}' instead of 'Figure \\ref{{...}}'.")
            log_str += f"⚠️ WARNING: Missing '~' (tilde) before the reference command in {len(matches)} places in total.\n    Example correction: Use 'Figure~\\ref{{...}}' instead of 'Figure \\ref{{...}}'.\n" 
        else:
            print("✅ Tilde (non-breaking space) usage is perfect.")
            log_str += "✅ Tilde (non-breaking space) usage is perfect.\n" 
            
        self.add_to_report("8. Tilde (~) Usage Check", log_str) 
        print("")

    def check_methodological_depth(self):
        """Step 9: Methodological Depth and Consistency Analysis (LLM)"""
        print("--- 9. Methodological Depth and Consistency Analysis (LLM) ---")
        log_str = "" 
        text_nodes = list(self.soup.text)
        full_text = " ".join(text_nodes)
        
        if len(full_text) < 2000:
            print("ℹ️ The document is currently too short to perform a depth analysis.\n")
            log_str += "ℹ️ The document is currently too short to perform a depth analysis.\n" 
            self.add_to_report("9. Methodological Depth and Consistency Analysis", log_str) 
            return

        prompt = f"""
        You are a highly critical, meticulous academic reviewer (Reviewer 2). 
        Below is the text of an academic article written by a student. I want you to check the "Methodological Integrity" of the article.
        
        Your tasks:
        1. Is the structure proposed/promised by the author in the Abstract and Introduction sections explained clearly, in detail, and with sufficient TECHNICAL DEPTH in the subsequent sections (Methodology, Proposed System, etc.)?
        2. Did the author assume the reader already knows the subject? Are there any vague, skimmed over, or logically skipped steps that would prevent someone reading it for the first time from reproducing the system (reproducibility)?
        
        Provide me with a critical but constructive feedback report using bullet points, addressing the author directly, and stating what has been left out. Keep it to a maximum of 3-4 points.
        
        Article Text:
        {full_text}
        """
        
        try:
            print("⏳ Reading the entire article and performing logical analysis (This may take a few seconds)...")
            
            response = self.client.models.generate_content(
                model='gemini-2.5-flash',
                contents=prompt
            )
            print("🔍 Reviewer Feedback:")
            print(response.text.strip())
            log_str += response.text.strip() + "\n" 
            print("-" * 50)
        except Exception as e:
            print(f"❌ LLM API Error: {e}")
            log_str += f"❌ LLM API Error: {e}\n" 
            
        self.add_to_report("9. Methodological Depth and Consistency Analysis", log_str) 
        print("")

    def generate_latex_report(self):
        """Writes the collected data to a .tex file"""
        report_path = os.path.join(self.base_dir, "Hakem_Raporu.tex")
        
        latex_header = r"""\documentclass[12pt,a4paper]{article}
            \usepackage[utf8]{inputenc}
            \usepackage[T1]{fontenc}
            \usepackage{geometry}
            \geometry{a4paper, margin=2cm}
            \usepackage{hyperref}
            \hypersetup{colorlinks=true, linkcolor=blue}
            
            \title{\textbf{Academic CI/CD Pipeline}\\ \Large Automated Reviewer Report}
            \author{Virtual Advisor (Reviewer 2)}
            \date{\today}
            
            \begin{document}
            \maketitle
            \tableofcontents
            \newpage
            """
        with open(report_path, "w", encoding="utf-8") as file:
            file.write(latex_header)
            
            for section_title, content in self.report_data:
                file.write(f"\\section{{{section_title}}}\n")
                
                # verbatim blocks REMOVED! Content is now written as normal text
                file.write(content + "\n\n")
                
            file.write("\\end{document}\n")
            
        print(f"📄 Great! All analysis results have been saved to '{report_path}' in LaTeX format.")
        print("💡 Tip: You can view this report as a PDF by compiling it with pdflatex or xelatex.")

    def run(self):
        """Run all checks sequentially"""
        self.check_grammar()
        self.check_figures()
        self.check_equations()
        self.check_acronyms()
        self.check_equation_introductions()
        self.check_hardcoded_refs()
        self.check_unreferenced_floats()
        self.check_tilde_usage()
        self.check_methodological_depth()
        self.generate_latex_report()
        print("🏁 Pipeline Completed. Fix the error report before going to your advisor!")


if __name__ == "__main__":
    
    # Paste your API key directly here inside the quotes:
    API_KEY = "AIzaSyAtl-8oDAqeUu9OThPpuIhtKAPp0upOhdQ"
        
    TEX_FILE = "main.tex" # The name of the .tex file you are using
    
    if os.path.exists(TEX_FILE):
        ci_tool = AcademicCICD(TEX_FILE, API_KEY)
        ci_tool.run()
    else:
        print(f"Error: '{TEX_FILE}' not found. Ensure you are in the working directory.")