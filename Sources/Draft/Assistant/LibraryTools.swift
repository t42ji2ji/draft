import Foundation

// The tools `Draft mcp` gives other AI apps (Claude Code, Codex, Cursor…): list, read, write and edit documents in
// the library. No cards: changes go straight to disk, coordinated, so an open document in Draft reloads (or, with
// unsaved edits, asks which version to keep). Paths are confined to the library and to the file types it lists.
enum LibraryTools {
    static var instructions: String {
        """
        Draft is a Markdown writing app on this Mac. Its library is the folder \(root.path): every document is a \
        plain-text file in it, and its subfolders are the folders in Draft's sidebar. Use these tools to list, read, \
        create and change documents (paths relative to the library). Changes are written to disk at once, with no \
        confirmation in Draft, and Draft shows them right away; read a document before changing it.

        Files
        - Documents have one of these extensions: \(Library.textExtensions.sorted().joined(separator: ", ")).
        - A new document is named after its title, with the extension .\(TextDocument.pathExtension) (the user's \
        setting) unless the user asks for another. UTF-8, \\n line endings.

        Writing: Draft follows GitHub-flavoured Markdown, plus a few additions.
        - # to ###### headings, **bold**, *italic*, ~~strikethrough~~, `code`, [links](url), ![images](path)
        - ==highlight==, ~subscript~, ^superscript^ (a single ~ is subscript, not strikethrough)
        - Lists with -, * or 1., nested by 2 spaces; tasks - [ ] and - [x]
        - > quotes (a blank line ends one); GitHub alerts: > [!NOTE], [!TIP], [!IMPORTANT], [!WARNING], [!CAUTION]
        - Pipe tables, fenced code with a language, ```mermaid diagrams, $inline$ and $$display$$ math, footnotes \
        [^1], :emoji: shortcodes
        - Definition lists: a term line, then a line starting with ": " and the definition
        - #hashtag anywhere in the text tags the document; Draft's sidebar lists the tags
        - [[Other document]] or [[Other document|label]] links to another document
        - A line that is only /name.png (or /other.md, /data.csv), relative to the document's folder, embeds that \
        file (content block)
        - YAML front matter between --- lines at the very top is not shown in the preview
        """
    }

    static let tools: [[String: Any]] = [
        tool("list_documents", "List the documents in Draft's library (or in one of its folders), newest first.",
             ["folder": "Folder relative to the library; omit for the whole library"], required: []),
        tool("read_document", "Read a document from Draft's library.",
             ["file": "Path relative to the library"], required: ["file"]),
        tool("write_document", "Create a document in Draft's library, or replace a document's whole text. Missing folders are created.",
             ["file": "Path relative to the library, with its extension", "content": "The complete text"], required: ["file", "content"]),
        tool("edit_document", "Replace one passage of a document in Draft's library. `find` must appear exactly once.",
             ["file": "Path relative to the library", "find": "Exact current text, enough to be unique",
              "replace": "The new text (empty to delete)"], required: ["file", "find", "replace"]),
    ]

    private static func tool(_ name: String, _ description: String, _ properties: [String: String], required: [String]) -> [String: Any] {
        ["name": name, "description": description,
         "inputSchema": ["type": "object", "properties": properties.mapValues { ["type": "string", "description": $0] },
                         "required": required]]
    }

    // The reply text, and whether it succeeded.
    static func call(_ name: String, _ args: [String: Any]) -> (String, Bool) {
        let arg = { (key: String) in args[key] as? String }
        do {
            switch name {
            case "list_documents":
                return (try list(arg("folder")), true)
            case "read_document":
                return (try read(resolve(arg("file"))), true)
            case "write_document":
                guard let content = arg("content") else { throw Failure("`content` is missing") }
                let url = try resolve(arg("file"))
                let existed = FileManager.default.fileExists(atPath: url.path)
                try write(content, to: url)
                return ("\(existed ? "Replaced" : "Created") \(relative(url)).", true)
            case "edit_document":
                guard let find = arg("find"), !find.isEmpty, let replace = arg("replace") else { throw Failure("`find` and `replace` are required") }
                let url = try resolve(arg("file"))
                let text = try read(url)
                let count = text.components(separatedBy: find).count - 1
                guard count == 1 else {
                    throw Failure(count == 0 ? "`find` is not in \(relative(url)); read it again and copy the text exactly"
                                             : "`find` appears \(count) times in \(relative(url)); include more text so it is unique")
                }
                try write(text.replacingOccurrences(of: find, with: replace), to: url)
                return ("Edited \(relative(url)).", true)
            default:
                return ("unknown tool \(name)", false)
            }
        } catch let failure as Failure {
            return (failure.message, false)
        } catch {
            return (error.localizedDescription, false)
        }
    }

    private struct Failure: Error {
        let message: String
        init(_ message: String) { self.message = message }
    }

    private static var root: URL { Library.rootURL }

    private static func relative(_ url: URL) -> String {
        String(url.path.dropFirst(root.path.count + 1))
    }

    // A library path (relative, or absolute inside the library) for a document Draft lists; nothing else.
    private static func resolve(_ file: String?) throws -> URL {
        guard let file, !file.isEmpty else { throw Failure("`file` is missing") }
        let url = (file.hasPrefix("/") || file.hasPrefix("~")
                   ? URL(fileURLWithPath: (file as NSString).expandingTildeInPath)
                   : root.appendingPathComponent(file)).standardizedFileURL
        guard inside(url), url.path != root.path else { throw Failure("\(file) is outside Draft's library (\(root.path))") }
        guard Library.textExtensions.contains(url.pathExtension.lowercased()) else {
            throw Failure("\(file): Draft only lists files ending in \(Library.textExtensions.sorted().map { "." + $0 }.joined(separator: ", "))")
        }
        return url
    }

    // Inside the library both as written and with symlinks resolved (the deepest part that exists).
    private static func inside(_ url: URL) -> Bool {
        func within(_ path: String, _ base: String) -> Bool { path == base || path.hasPrefix(base + "/") }
        var existing = url
        while !FileManager.default.fileExists(atPath: existing.path), existing.path != "/" { existing.deleteLastPathComponent() }
        return within(url.path, root.path)
            && within(existing.resolvingSymlinksInPath().path, root.resolvingSymlinksInPath().path)
    }

    private static func coordinate(_ url: URL, writing: Bool, _ body: (URL) throws -> Void) throws {
        var coordError: NSError?
        var bodyError: Error?
        let coordinator = NSFileCoordinator(filePresenter: nil)
        if writing {
            coordinator.coordinate(writingItemAt: url, options: [], error: &coordError) { u in
                do { try body(u) } catch { bodyError = error }
            }
        } else {
            coordinator.coordinate(readingItemAt: url, options: [], error: &coordError) { u in
                do { try body(u) } catch { bodyError = error }
            }
        }
        if let error = coordError ?? bodyError { throw error }
    }

    private static func read(_ url: URL) throws -> String {
        guard FileManager.default.fileExists(atPath: url.path) else { throw Failure("\(relative(url)) does not exist") }
        var text = ""
        try coordinate(url, writing: false) { u in
            let data = try Data(contentsOf: u)
            if let s = String(data: data, encoding: .utf8) { text = s; return }
            var converted: NSString?
            var lossy = ObjCBool(false)
            _ = NSString.stringEncoding(for: data, encodingOptions: [.allowLossyKey: false], convertedString: &converted, usedLossyConversion: &lossy)
            guard let converted else { throw Failure("\(relative(url)): the text encoding could not be determined") }
            text = converted as String
        }
        return text
    }

    private static func write(_ text: String, to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try coordinate(url, writing: true) { u in try Data(text.utf8).write(to: u, options: .atomic) }
    }

    private static func list(_ folder: String?) throws -> String {
        var base = root
        if let folder, !folder.isEmpty {
            base = (folder.hasPrefix("/") ? URL(fileURLWithPath: folder) : root.appendingPathComponent(folder)).standardizedFileURL
            guard inside(base) else { throw Failure("\(folder) is outside Draft's library (\(root.path))") }
        }
        let keys: [URLResourceKey] = [.contentModificationDateKey, .isDirectoryKey]
        guard let walker = FileManager.default.enumerator(at: base, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles]) else {
            throw Failure("\(folder ?? root.path) does not exist")
        }
        var files: [(String, Date)] = []
        for case let url as URL in walker where Library.textExtensions.contains(url.pathExtension.lowercased()) {
            let values = try? url.resourceValues(forKeys: Set(keys))
            if values?.isDirectory == true { continue }
            files.append((relative(url.standardizedFileURL), values?.contentModificationDate ?? .distantPast))
        }
        guard !files.isEmpty else { return "No documents." }
        let format = DateFormatter()
        format.dateFormat = "yyyy-MM-dd HH:mm"
        return files.sorted { $0.1 > $1.1 }.map { "\($0.0)  (\(format.string(from: $0.1)))" }.joined(separator: "\n")
    }
}
