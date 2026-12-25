"""Builds everything for the realistic look into out/. Whole run: about 6 minutes, most of it is the sewing of the clothes.
make.py            everything
make.py truck      only one of: tex, chief, lanky, nozzleman, cook, hands, truck, shed, yard"""
import subprocess, sys, os
HERE = os.path.dirname(os.path.abspath(__file__)); PEOPLE = ["chief", "lanky", "nozzleman", "cook", "hands"]
for part in sys.argv[1:] or ["tex", *PEOPLE, "truck", "shed", "yard"]:
    print("---", part, flush=True)
    subprocess.run([sys.executable, os.path.join(HERE, "people.py" if part in PEOPLE else part + ".py")] + ([part] if part in PEOPLE else []), check=True)
