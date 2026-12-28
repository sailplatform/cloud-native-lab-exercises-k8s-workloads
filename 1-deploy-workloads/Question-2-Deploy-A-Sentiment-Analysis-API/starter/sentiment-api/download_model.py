"""Download the model from Hugging Face and save it in a folder.

Run it once before you start the app or run the tests:

    poetry run python download_model.py

The app then loads the model from that folder (MODEL_DIR), so it never
needs the internet while it runs.
"""

import os

from transformers import AutoModelForSequenceClassification, AutoTokenizer

# The model's name on Hugging Face: https://huggingface.co/<MODEL_ID>
MODEL_ID = "distilbert/distilbert-base-uncased-finetuned-sst-2-english"

# Where to save the model. The app reads the same variable.
MODEL_DIR = os.environ.get("MODEL_DIR", "model")

print(f"Downloading {MODEL_ID} to {MODEL_DIR}/ ...")
AutoTokenizer.from_pretrained(MODEL_ID).save_pretrained(MODEL_DIR)
AutoModelForSequenceClassification.from_pretrained(MODEL_ID).save_pretrained(MODEL_DIR)
print("Done.")
