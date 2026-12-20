# http

Convenience API over `curl`. `download` returns the curl response record. `get_text_to_file` and `post_text_to_file` return dictionaries containing HTTP status, success flag, body, output path and error. Responses are saved to disk first; these functions then read the file as UTF-8 text. Use `curl` directly for binary transfers.
