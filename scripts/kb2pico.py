import re
import os 
import shutil


ORIG_FOLDER = "/Users/tamasbures/Temp/kb"
CONTENT_FOLDER = "/Users/tamasbures/Temp/kb_content"

shutil.rmtree(CONTENT_FOLDER)
shutil.copytree(ORIG_FOLDER,CONTENT_FOLDER)

README_METADATA = """/*
Title: {title}
Author: menu
Template: toc
*/

"""

EXCLUDED_DIRS = [".git", "scripts"]
EXCLUDED_FILES = [".gitignore"]

for curdir,dirs,files in os.walk(CONTENT_FOLDER):
    print((curdir,dirs,files))
    print(os.path.basename(curdir))
    if os.path.basename(curdir) in EXCLUDED_DIRS:
        shutil.rmtree(os.path.abspath(curdir))
    else:
        for file_name in files:
            if os.path.basename(file_name) in EXCLUDED_FILES:
                os.remove(os.path.abspath(os.path.join(curdir,file_name)))
            elif os.path.splitext(file_name)[1].lower() == ".md":
                # Get file content
                file_path = os.path.abspath(os.path.join(curdir,file_name))
                content = ""
                with open(file_path,"r") as f:
                    content = f.read()
                            
                if "README" in file_name:
                    # README files get special treatment
                    title = ""
                    
                    # Check if metadata with Title is present or not
                    title_match = re.match("\[metadata\].*\/\*[\s\S]*Title:(.*?)\n[\s\S]*\*\/\)",content)
                    if title_match:
                        title = title_match.groups()[0].strip(" ")
                    else:
                        # If there is no metadata, then get the first Headers data, and set that to title
                        for i in content.split("\n"):
                            match = re.match("#([\s\S]*)",i)
                            if match:
                                title = match.groups()[0].strip(" ")
                                break
                    
                    if len(title) == 0:
                        title = os.path.dirname(curdir)
                    content = re.sub("\[metadata\].*(\/\*[\s\S]+\*\/)\)","",content)
                    
                    with open(os.path.abspath(os.path.join(curdir,"index.md")),"w") as f:
                        f.write(README_METADATA.format(title=title))
                        f.write(content)

                    os.remove(os.path.abspath(os.path.join(curdir,file_name)))
            
                else:
                    # Normalize metadata

                    content = re.sub("\[metadata\].*(\/\*[\s\S]+\*\/)\)","\g<1>",content)
                    with open(file_path,"w") as f:
                        f.write(content)
        
