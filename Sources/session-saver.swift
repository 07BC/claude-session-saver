#!/usr/bin/env swift

// session-saver.swift
// Reads Claude Code transcript from stdin (hook input) and saves
// to a markdown file.
//
// Triggered by Claude Code hooks:
//   - PostToolUse (every 10 tool calls) → periodic save
//   - Stop → final save on session exit

import Foundation

// MARK: - Config

let home = ProcessInfo.processInfo.environment["HOME"] ?? NSHomeDirectory()

// Output directory. Override with CLAUDE_SESSION_SAVER_OUTPUT env var.
let outputDir: String = {
  let env = ProcessInfo.processInfo.environment
  if let custom = env["CLAUDE_SESSION_SAVER_OUTPUT"], !custom.isEmpty {
    return custom
  }
  return home + "/claude-sessions"
}()

let toolCallThreshold = 10

// MARK: - Hook input model

struct HookInput: Decodable {
  let session_id: String?
  let transcript_path: String?
  let tool_name: String?
  let tool_use_id: String?
  let hook_event_name: String?
}

// MARK: - Helpers

func isoTimestamp() -> String {
  let formatter = ISO8601DateFormatter()
  formatter.formatOptions = [.withFullDate, .withTime, .withColonSeparatorInTime]
  return formatter.string(from: Date())
}

func datestamp() -> String {
  let formatter = DateFormatter()
  formatter.dateFormat = "yyyy-MM-dd"
  return formatter.string(from: Date())
}

func safeFilename(from sessionId: String) -> String {
  // Use first 8 chars of session ID for brevity
  let short = String(sessionId.prefix(8))
  return "session-\(short)-\(datestamp()).md"
}

func toolCallCount(in transcriptPath: String) -> Int {
  guard let data = FileManager.default.contents(atPath: transcriptPath),
        let content = String(data: data, encoding: .utf8) else { return 0 }
  // Each tool use appears as a role:tool_use block — count occurrences
  let marker = "\"type\":\"tool_use\""
  var count = 0
  var searchRange = content.startIndex..<content.endIndex
  while let range = content.range(of: marker, range: searchRange) {
    count += 1
    searchRange = range.upperBound..<content.endIndex
  }
  return count
}

func formatTranscript(from transcriptPath: String, sessionId: String, isFinal: Bool) -> String? {
  guard let data = FileManager.default.contents(atPath: transcriptPath),
        let raw = String(data: data, encoding: .utf8) else { return nil }

  // Parse as JSON array of message objects if possible, else use raw
  var body = raw
  if let jsonData = raw.data(using: .utf8),
     let messages = try? JSONSerialization.jsonObject(with: jsonData) as? [[String: Any]] {
    var lines: [String] = []
    for msg in messages {
      let role = msg["role"] as? String ?? "unknown"
      let prefix: String
      switch role {
      case "user":      prefix = "**You**"
      case "assistant": prefix = "**Claude**"
      default:          prefix = "**\(role)**"
      }
      // Content can be string or array
      var text = ""
      if let str = msg["content"] as? String {
        text = str
      } else if let arr = msg["content"] as? [[String: Any]] {
        text = arr.compactMap { block -> String? in
          if block["type"] as? String == "text" {
            return block["text"] as? String
          }
          if block["type"] as? String == "tool_use" {
            let name = block["name"] as? String ?? "tool"
            return "_[tool call: \(name)]_"
          }
          return nil
        }.joined(separator: "\n")
      }
      guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { continue }
      lines.append("\(prefix)\n\(text)")
      lines.append("---")
    }
    body = lines.joined(separator: "\n\n")
  }

  let saveType = isFinal ? "final" : "periodic"
  let header = """
  ---
  session_id: \(sessionId)
  saved_at: \(isoTimestamp())
  save_type: \(saveType)
  tags: [claude-session, ai-knowledge]
  ---

  # Claude Code Session — \(datestamp())

  > Session ID: `\(sessionId)`
  > Saved: \(isoTimestamp()) (\(saveType))

  """
  return header + body
}

func ensureDirectory(_ path: String) throws {
  var isDir: ObjCBool = false
  if !FileManager.default.fileExists(atPath: path, isDirectory: &isDir) {
    try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: true)
  }
}

func save(content: String, to path: String) throws {
  try content.write(toFile: path, atomically: true, encoding: .utf8)
}

// MARK: - Main

func main() {
  // Read hook JSON from stdin
  let stdinData = FileHandle.standardInput.readDataToEndOfFile()

  guard let input = try? JSONDecoder().decode(HookInput.self, from: stdinData) else {
    // Not a recognised hook payload — exit silently
    exit(0)
  }

  let sessionId = input.session_id ?? "unknown"
  let transcriptPath = input.transcript_path ?? ""
  let hookEvent = input.hook_event_name ?? ""

  // Decide whether to save
  let isFinal = hookEvent == "Stop"
  let isPeriodic = hookEvent == "PostToolUse"

  guard isFinal || isPeriodic else { exit(0) }

  if isPeriodic {
    // Only save every N tool calls
    let count = toolCallCount(in: transcriptPath)
    guard count > 0, count % toolCallThreshold == 0 else { exit(0) }
  }

  guard !transcriptPath.isEmpty,
        let content = formatTranscript(from: transcriptPath, sessionId: sessionId, isFinal: isFinal) else {
    exit(0)
  }

  let filename = safeFilename(from: sessionId)
  let finalFilename: String
  if isPeriodic {
    let count = toolCallCount(in: transcriptPath)
    finalFilename = filename.replacingOccurrences(of: ".md", with: "-t\(count).md")
  } else {
    finalFilename = filename
  }
  let outputPath = "\(outputDir)/\(finalFilename)"

  do {
    try ensureDirectory(outputDir)
    try save(content: content, to: outputPath)
    print("Session saved → \(outputDir)/\(finalFilename)")
  } catch {
    fputs("session-saver error: \(error)\n", stderr)
    exit(1)
  }
}

main()
