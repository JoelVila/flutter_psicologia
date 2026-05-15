import os
import re

def process_dart_file(filepath):
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()

    # Regex to find standard error snackbars. Handles multiline and optional trailing commas.
    # Pattern looks for: ScaffoldMessenger.of(context).showSnackBar( ... Text(MESSAGE) ... backgroundColor: Colors.red/orange/etc ... )
    
    # We will use a regex that looks specifically for any ScaffoldMessenger containing a SnackBar with a backgroundColor like Colors.red or similar.
    # To be safe and capture the message accurately:
    pattern = re.compile(
        r"ScaffoldMessenger\.of\([^)]+\)\.showSnackBar\(\s*SnackBar\(\s*content:\s*Text\(([^)]+)\)[^;]*?backgroundColor:\s*(?:Colors\.(?:red|orange)[^)]*|const Color\([^)]+\))\s*,?\s*\)\s*,?\s*\)\s*;",
        re.DOTALL
    )
    
    # Replacement function
    def replacer(match):
        msg = match.group(1).strip()
        return f"UIUtils.showCustomError(context, {msg});"
    
    new_content, count = pattern.subn(replacer, content)
    
    # There are also variations where backgroundColor comes FIRST or after.
    pattern_alt = re.compile(
         r"ScaffoldMessenger\.of\([^)]+\)\.showSnackBar\(\s*SnackBar\(\s*backgroundColor:[^,]+,\s*content:\s*Text\(([^)]+)\)[^)]*\)\s*,?\s*\)\s*;",
         re.DOTALL
    )
    new_content, count2 = pattern_alt.subn(replacer, new_content)
    
    # Check if we made replacements and if we need to import UIUtils
    total_count = count + count2
    if total_count > 0:
        if "UIUtils" not in content and "import 'package:psicologia_app/utils/ui_utils.dart';" not in new_content:
            # Add import after the last import line
            import_statement = "import 'package:psicologia_app/utils/ui_utils.dart';\n"
            lines = new_content.split('\n')
            last_import_idx = -1
            for i, line in enumerate(lines):
                if line.startswith('import '):
                    last_import_idx = i
            
            if last_import_idx != -1:
                lines.insert(last_import_idx + 1, import_statement)
            else:
                lines.insert(0, import_statement)
                
            new_content = '\n'.join(lines)
            
        with open(filepath, 'w', encoding='utf-8') as f:
            f.write(new_content)
        print(f"Replaced {total_count} occurrences in {filepath}")

def main():
    lib_dir = "c:/Users/User/Pictures/proyecto/flutter_psicologia/lib"
    for root, dirs, files in os.walk(lib_dir):
        for file in files:
            if file.endswith(".dart"):
                process_dart_file(os.path.join(root, file))

if __name__ == '__main__':
    main()
