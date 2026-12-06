import SwiftUI

/// Fila de error o aviso con icono, para no depender solo del color.
struct IssueRow: View {
    enum Style {
        case error
        case warning
    }

    let message: String
    var detail: String?
    var style: Style = .error

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(message)
                if let detail {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        } icon: {
            Image(systemName: style == .error ? "xmark.octagon.fill" : "exclamationmark.triangle.fill")
                .foregroundStyle(style == .error ? .red : .orange)
        }
        .font(.subheadline)
    }
}

/// Mensaje de validación bajo un campo de formulario.
struct FieldMessage: View {
    let text: String
    var isError = true

    var body: some View {
        Label(text, systemImage: isError ? "xmark.circle.fill" : "info.circle")
            .font(.caption)
            .foregroundStyle(isError ? Color.red : Color.secondary)
    }
}
