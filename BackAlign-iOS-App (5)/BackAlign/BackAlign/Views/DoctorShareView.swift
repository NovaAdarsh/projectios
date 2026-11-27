import SwiftUI
import PDFKit

struct DoctorShareView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var generatedPDFURL: URL?
    @State private var showPreviewSheet = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Patient & Physiotherapist Details") {
                    TextField("Patient Name", text: $dataStore.profile.patientName)
                    TextField("Physiotherapist / Doctor Name", text: $dataStore.profile.physiotherapistName)
                    TextField("Clinic / Hospital", text: $dataStore.profile.clinicName)
                    TextField("Care Focus / Diagnosis Note", text: $dataStore.profile.diagnosisNote)
                }

                Section("Report Contents") {
                    LabeledContent("Logged Exercise Sessions", value: "\(dataStore.sessions.count)")
                    LabeledContent("Pain Check-Ins", value: "\(dataStore.painCheckIns.count)")
                    LabeledContent(
                        "Average Posture Accuracy",
                        value: dataStore.sessions.isEmpty ? "—" : "\(Int(dataStore.averagePostureAccuracy))%"
                    )
                }

                Section("Clinical PDF Export") {
                    Button {
                        generatedPDFURL = DoctorReportGenerator.generatePDF(
                            profile: dataStore.profile,
                            sessions: dataStore.sessions,
                            checkIns: dataStore.painCheckIns
                        )
                        if generatedPDFURL != nil {
                            showPreviewSheet = true
                        }
                    } label: {
                        Label("Generate & Preview Doctor Report (PDF)", systemImage: "doc.richtext.fill")
                    }

                    if let pdfURL = generatedPDFURL {
                        ShareLink(
                            item: pdfURL,
                            subject: Text("BackAlign Home Physiotherapy Progress Report"),
                            message: Text("Attached is my latest BackAlign home exercise adherence, posture accuracy, and pain progress summary.")
                        ) {
                            Label("Share Report with Physiotherapist", systemImage: "square.and.arrow.up")
                                .fontWeight(.semibold)
                        }
                    }
                }

                Section {
                    Text("All posture analysis runs on-device using Apple Vision. No camera video is recorded or uploaded; only the clinical summary PDF you explicitly export is shared.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Doctor Share")
            .sheet(isPresented: $showPreviewSheet) {
                if let url = generatedPDFURL {
                    NavigationStack {
                        PDFPreviewRepresentable(url: url)
                            .navigationTitle("Clinical Report")
                            .navigationBarTitleDisplayMode(.inline)
                            .toolbar {
                                ToolbarItem(placement: .topBarLeading) {
                                    Button("Done") { showPreviewSheet = false }
                                }
                                ToolbarItem(placement: .topBarTrailing) {
                                    ShareLink(item: url) {
                                        Label("Share", systemImage: "square.and.arrow.up")
                                    }
                                }
                            }
                    }
                }
            }
        }
    }
}

struct PDFPreviewRepresentable: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.document = PDFDocument(url: url)
        return pdfView
    }

    func updateUIView(_ uiView: PDFView, context: Context) {
        uiView.document = PDFDocument(url: url)
    }
}
