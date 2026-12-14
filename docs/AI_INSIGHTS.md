# AI Insights

The delivered app provides deterministic on-device insights from GitHub REST API data (followers, fetched repository stars/forks and language labels). This is usable without an AI key and is intentionally labeled rule-based.

To add a generative model later, call it only through a secured backend/Cloud Function. Do not ship an API key in the mobile binary. Send only the minimum public GitHub statistics required, validate output, apply rate limits, and provide a non-AI fallback.
