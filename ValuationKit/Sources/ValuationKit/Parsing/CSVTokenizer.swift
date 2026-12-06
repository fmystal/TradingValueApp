import Foundation

/// Separación de un CSV en filas y celdas (RFC 4180), con saltos de línea CRLF, LF o CR.
enum CSVTokenizer {
    /// Divide el texto en filas. Los saltos de línea entre comillas forman parte de la celda.
    static func records(in text: String) -> [String] {
        var records: [String] = []
        var current = ""
        var insideQuotes = false
        for character in text {
            if character == "\"" {
                insideQuotes.toggle()
                current.append(character)
            } else if !insideQuotes, character.isLineBreak {
                records.append(current)
                current = ""
            } else {
                current.append(character)
            }
        }
        if !current.isEmpty {
            records.append(current)
        }
        return records
    }

    /// Divide una fila en celdas. `""` dentro de comillas representa una comilla literal.
    static func cells(of record: String, separator: Character) -> [String] {
        var cells: [String] = []
        var current = ""
        var insideQuotes = false
        var characters = record.makeIterator()
        var pending: Character? = characters.next()

        while let character = pending {
            pending = characters.next()
            if insideQuotes {
                if character == "\"" {
                    if pending == "\"" {
                        current.append("\"")
                        pending = characters.next()
                    } else {
                        insideQuotes = false
                    }
                } else {
                    current.append(character)
                }
            } else if character == "\"", current.allSatisfy(\.isWhitespace) {
                current = ""
                insideQuotes = true
            } else if character == separator {
                cells.append(current)
                current = ""
            } else {
                current.append(character)
            }
        }
        cells.append(current)
        return cells
    }
}

private extension Character {
    /// En Swift, "\r\n" es un único `Character`.
    var isLineBreak: Bool {
        self == "\n" || self == "\r" || self == "\r\n"
    }
}
