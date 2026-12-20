# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package http

# Convenience facade over libcurl. Responses are written to a specified file;
# use get_text_to_file() for text resources and inspect the returned status.

import curl
import fs

public sig download(url: String, output_path: String, timeout_ms: Int = 30000) -> curl.Response {
  return curl.get_to_file(url, output_path, timeout_ms)
}

public sig get_text_to_file(url: String, output_path: String, timeout_ms: Int = 30000) -> Any {
  let response = curl.get_to_file(url, output_path, timeout_ms)
  var body = ""
  if response.transfer_code == curl.CURLE_OK && fs.is_file(output_path) {
    body = fs.read_text(output_path)
  }
  return {"status": response.status, "ok": response.ok(), "body": body,
          "path": output_path, "error": response.error}
}

public sig post_text_to_file(url: String, body: String, output_path: String, timeout_ms: Int = 30000) -> Any {
  let response = curl.post_to_file(url, body, output_path, timeout_ms)
  var result_body = ""
  if response.transfer_code == curl.CURLE_OK && fs.is_file(output_path) {
    result_body = fs.read_text(output_path)
  }
  return {"status": response.status, "ok": response.ok(), "body": result_body,
          "path": output_path, "error": response.error}
}
