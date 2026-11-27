import UIKit
import Foundation

struct DoctorReportGenerator {
    static func generatePDF(
        profile: PatientProfile,
        sessions: [RehabSession],
        checkIns: [DailyPainCheckIn]
    ) -> URL? {
        let pageWidth: CGFloat = 612
        let pageHeight: CGFloat = 792
        let margin: CGFloat = 44
        let contentWidth = pageWidth - (margin * 2)

        let pdfRenderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight))
        let fileName = "BackAlign_Clinical_Progress_\(formattedFileDate()).pdf"
        let outputURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)

        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .short

        let shortDateFormatter = DateFormatter()
        shortDateFormatter.dateStyle = .short

        let data = pdfRenderer.pdfData { context in
            context.beginPage()
            var y: CGFloat = margin

            // Header Banner
            let accentColor = UIColor(red: 0.06, green: 0.46, blue: 0.43, alpha: 1.0)
            let headerRect = CGRect(x: margin, y: y, width: contentWidth, height: 64)
            let headerPath = UIBezierPath(roundedRect: headerRect, cornerRadius: 10)
            accentColor.setFill()
            headerPath.fill()

            let titleAttr: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 20, weight: .bold),
                .foregroundColor: UIColor.white
            ]
            let subAttr: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 11, weight: .regular),
                .foregroundColor: UIColor.white.withAlphaComponent(0.9)
            ]
            "BackAlign — Home Physiotherapy Progress Report".draw(
                at: CGPoint(x: margin + 16, y: y + 12),
                withAttributes: titleAttr
            )
            "Generated \(dateFormatter.string(from: Date()))".draw(
                at: CGPoint(x: margin + 16, y: y + 39),
                withAttributes: subAttr
            )
            y += 82

            // Patient & Clinician Information
            y = drawSectionHeading("Patient & Care Team", y: y, margin: margin, accent: accentColor)

            let patientDisplay = profile.patientName.isEmpty ? "Not specified" : profile.patientName
            let physioDisplay = profile.physiotherapistName.isEmpty ? "Not specified" : profile.physiotherapistName
            let clinicDisplay = profile.clinicName.isEmpty ? "Not specified" : profile.clinicName

            let infoLines = [
                "Patient: \(patientDisplay)",
                "Physiotherapist / Doctor: \(physioDisplay)   |   Clinic: \(clinicDisplay)",
                "Care Focus: \(profile.diagnosisNote)"
            ]
            for line in infoLines {
                y = drawBodyText(line, y: y, margin: margin, width: contentWidth)
            }
            y += 12

            // Summary KPI Row
            y = drawSectionHeading("Adherence & Posture Summary", y: y, margin: margin, accent: accentColor)

            let avgPosture = sessions.isEmpty
                ? 0
                : sessions.reduce(0.0) { $0 + $1.averagePostureScore } / Double(sessions.count)
            let avgPainBefore = sessions.isEmpty
                ? 0
                : Double(sessions.reduce(0) { $0 + $1.painBefore }) / Double(sessions.count)
            let avgPainAfter = sessions.isEmpty
                ? 0
                : Double(sessions.reduce(0) { $0 + $1.painAfter }) / Double(sessions.count)

            let kpis: [(String, String)] = [
                ("Total Sessions", "\(sessions.count)"),
                ("Avg Posture Score", String(format: "%.0f%%", avgPosture)),
                ("Avg Pain (Pre → Post)", String(format: "%.1f → %.1f / 10", avgPainBefore, avgPainAfter)),
                ("Pain Check-Ins", "\(checkIns.count)")
            ]

            let boxWidth = (contentWidth - 24) / 4
            for (index, item) in kpis.enumerated() {
                let bx = margin + CGFloat(index) * (boxWidth + 8)
                let rect = CGRect(x: bx, y: y, width: boxWidth, height: 54)
                UIColor(white: 0.96, alpha: 1.0).setFill()
                UIBezierPath(roundedRect: rect, cornerRadius: 8).fill()

                item.1.draw(
                    at: CGPoint(x: bx + 8, y: y + 10),
                    withAttributes: [
                        .font: UIFont.systemFont(ofSize: 13, weight: .bold),
                        .foregroundColor: UIColor.label
                    ]
                )
                item.0.draw(
                    at: CGPoint(x: bx + 8, y: y + 31),
                    withAttributes: [
                        .font: UIFont.systemFont(ofSize: 9.5, weight: .medium),
                        .foregroundColor: UIColor.secondaryLabel
                    ]
                )
            }
            y += 72

            // Recent Sessions Table
            y = drawSectionHeading("Recent Guided Exercise Sessions", y: y, margin: margin, accent: accentColor)

            if sessions.isEmpty {
                y = drawBodyText("No guided exercise sessions recorded yet.", y: y, margin: margin, width: contentWidth)
            } else {
                let headerText = "Date          Exercise                         Reps    Posture   Pain (Pre→Post)"
                headerText.draw(
                    at: CGPoint(x: margin, y: y),
                    withAttributes: [
                        .font: UIFont.monospacedSystemFont(ofSize: 9.5, weight: .bold),
                        .foregroundColor: accentColor
                    ]
                )
                y += 18

                for session in sessions.prefix(12) {
                    if y > pageHeight - 90 {
                        context.beginPage()
                        y = margin
                    }

                    let dateStr = shortDateFormatter.string(from: session.date).padding(toLength: 12, withPad: " ", startingAt: 0)
                    let exStr = String(session.exerciseName.prefix(30)).padding(toLength: 32, withPad: " ", startingAt: 0)
                    let repsStr = "\(session.completedReps)/\(session.targetReps)".padding(toLength: 8, withPad: " ", startingAt: 0)
                    let scoreStr = String(format: "%.0f%%", session.averagePostureScore).padding(toLength: 10, withPad: " ", startingAt: 0)
                    let painStr = "\(session.painBefore) → \(session.painAfter)"

                    let row = "\(dateStr)  \(exStr) \(repsStr)\(scoreStr)\(painStr)"
                    row.draw(
                        at: CGPoint(x: margin, y: y),
                        withAttributes: [
                            .font: UIFont.monospacedSystemFont(ofSize: 9.5, weight: .regular),
                            .foregroundColor: UIColor.black
                        ]
                    )
                    y += 16

                    if !session.keyCorrections.isEmpty {
                        let cues = "   Form cues triggered: " + session.keyCorrections.joined(separator: "; ")
                        y = drawBodyText(cues, y: y, margin: margin, width: contentWidth, fontSize: 9.0, color: .darkGray)
                    }
                    if !session.notes.isEmpty {
                        y = drawBodyText("   Patient note: \(session.notes)", y: y, margin: margin, width: contentWidth, fontSize: 9.0, color: .darkGray)
                    }
                    y += 4
                }
            }

            // Clinical Disclaimer Footer
            let disclaimer = "Note: BackAlign camera posture tracking provides home-exercise guidance and self-reported adherence metrics. It is not a diagnostic medical device; please review alongside clinical assessment."
            let footerRect = CGRect(x: margin, y: pageHeight - 54, width: contentWidth, height: 36)
            disclaimer.draw(
                in: footerRect,
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 8.5, weight: .regular),
                    .foregroundColor: UIColor.gray
                ]
            )
        }

        do {
            try data.write(to: outputURL, options: .atomic)
            return outputURL
        } catch {
            return nil
        }
    }

    private static func drawSectionHeading(_ text: String, y: CGFloat, margin: CGFloat, accent: UIColor) -> CGFloat {
        text.draw(
            at: CGPoint(x: margin, y: y),
            withAttributes: [
                .font: UIFont.systemFont(ofSize: 13.5, weight: .semibold),
                .foregroundColor: accent
            ]
        )
        return y + 22
    }

    private static func drawBodyText(
        _ text: String,
        y: CGFloat,
        margin: CGFloat,
        width: CGFloat,
        fontSize: CGFloat = 10.5,
        color: UIColor = .black
    ) -> CGFloat {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: fontSize, weight: .regular),
            .foregroundColor: color
        ]
        let rect = CGRect(x: margin, y: y, width: width, height: 60)
        let bounding = (text as NSString).boundingRect(
            with: CGSize(width: width, height: 200),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: attributes,
            context: nil
        )
        text.draw(in: rect, withAttributes: attributes)
        return y + ceil(bounding.height) + 4
    }

    private static func formattedFileDate() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }
}
