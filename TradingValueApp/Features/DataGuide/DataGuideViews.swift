import CoreTransferable
import SwiftUI
import UniformTypeIdentifiers
import ValuationKit

/// Plantilla CSV para compartir o guardar en Archivos con su nombre de fichero (RF-11.1).
nonisolated struct CSVTemplateFile: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { _ in
            CSVTemplate.data
        }
        .suggestedFileName(CSVTemplate.fileName)
    }
}

/// Botón para descargar la plantilla CSV. Se usa en Plantillas, en el menú «+»,
/// en el estado vacío de la lista y en Ajustes.
struct TemplateShareLink: View {
    var title: LocalizedStringKey = "Descargar plantilla CSV"

    var body: some View {
        ShareLink(
            item: CSVTemplateFile(),
            preview: SharePreview(CSVTemplate.fileName, image: Image(systemName: "tablecells"))
        ) {
            Label(title, systemImage: "arrow.down.doc")
        }
    }
}

/// Pestaña Plantillas: descarga y las indicaciones para rellenarlas.
struct TemplatesView: View {
    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Plantilla de empresa", systemImage: "tablecells")
                        .font(.headline)
                    Text("Fichero CSV con los datos generales y 10 años de histórico de una empresa ficticia. Ábrelo en Numbers, Excel o Google Sheets, sustituye los valores y vuelve a importarlo.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    TemplateShareLink(title: "Descargar plantilla")
                        .buttonStyle(.borderedProminent)
                        .padding(.top, 4)
                }
                .padding(.vertical, 4)
            } header: {
                Text("Descargar")
            } footer: {
                Text("Cuando la tengas rellena: Empresas › + › Importar fichero.")
            }

            GuideTopicSections()
        }
        .navigationTitle("Plantillas")
    }
}

/// Guía completa "Cómo obtener los datos" (RF-11.3), para Ajustes y los enlaces de ayuda.
struct DataGuideView: View {
    var body: some View {
        List {
            GuideTopicSections()
        }
        .navigationTitle("Cómo obtener los datos")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Lista de temas de la guía agrupados.
private struct GuideTopicSections: View {
    var body: some View {
        ForEach(GuideTopic.groups.indices, id: \.self) { index in
            let group = GuideTopic.groups[index]
            Section {
                ForEach(group.topics) { topic in
                    NavigationLink {
                        GuideTopicView(topic: topic)
                    } label: {
                        Label {
                            Text(topic.title)
                        } icon: {
                            Image(systemName: topic.systemImage)
                        }
                    }
                }
            } header: {
                Text(group.title)
            }
        }
    }
}

/// Un tema de la guía: resumen y apartados.
struct GuideTopicView: View {
    let topic: GuideTopic

    var body: some View {
        List {
            Section {
                Text(topic.summary)
                    .font(.body)
            }
            ForEach(topic.sections, id: \.self) { section in
                Section {
                    Text(section.body)
                } header: {
                    Text(section.title)
                }
            }
            if topic != .commonErrors {
                Section {
                    NavigationLink {
                        GuideTopicView(topic: .commonErrors)
                    } label: {
                        Label("Errores frecuentes", systemImage: GuideTopic.commonErrors.systemImage)
                    }
                    NavigationLink {
                        DataGuideView()
                    } label: {
                        Label("Toda la guía", systemImage: "list.bullet")
                    }
                }
            }
        }
        .navigationTitle(Text(topic.title))
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Ayuda de un campo presentada en una hoja (RF-11.4, RF-11.5).
struct GuideSheet: View {
    let topic: GuideTopic
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            GuideTopicView(topic: topic)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Cerrar") { dismiss() }
                    }
                }
        }
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    NavigationStack {
        TemplatesView()
    }
}
