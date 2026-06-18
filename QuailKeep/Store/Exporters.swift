//
//  Exporters.swift
//  QuailKeep
//
//  PDF + CSV report generation and a UIKit share sheet wrapper.
//

import SwiftUI
import UIKit

// MARK: - CSV

enum CSVExporter {
    static func coveysCSV(_ store: QuailStore) -> String {
        var rows = ["Covey,Line,Purpose,Setup,Birds,Age (days),Stage,Eggs today,Lay %,Avg weight (g)"]
        for c in store.coveys {
            let age = CycleEngine.ageDays(c)
            let stage = CycleEngine.stage(c).title
            let eggs = store.eggsToday(c.id)
            let lay = LayEngine.evaluate(eggsToday: eggs, count: c.count, line: c.line).rate * 100
            rows.append("\(esc(c.name)),\(c.line.title),\(c.purpose.title),\(c.setup.title),\(c.count),\(age),\(stage),\(eggs),\(String(format: "%.0f", lay)),\(String(format: "%.0f", c.avgWeightG))")
        }
        return rows.joined(separator: "\n")
    }

    static func salesCSV(_ store: QuailStore) -> String {
        var rows = ["Date,Kind,Quantity,Unit price,Total,Note"]
        let df = DateFormatter(); df.dateStyle = .short
        for s in store.sales.sorted(by: { $0.date > $1.date }) {
            rows.append("\(df.string(from: s.date)),\(s.kind.title),\(s.quantity),\(String(format: "%.2f", s.unitPrice)),\(String(format: "%.2f", s.total)),\(esc(s.note))")
        }
        return rows.joined(separator: "\n")
    }

    private static func esc(_ s: String) -> String {
        s.contains(",") || s.contains("\"") ? "\"\(s.replacingOccurrences(of: "\"", with: "\"\""))\"" : s
    }

    static func write(_ text: String, name: String) -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        do { try text.write(to: url, atomically: true, encoding: .utf8); return url } catch { return nil }
    }
}

// MARK: - PDF

enum PDFExporter {
    static func report(store: QuailStore, settings: AppSettings) -> URL? {
        let pageW: CGFloat = 595, pageH: CGFloat = 842 // A4 @72dpi
        let margin: CGFloat = 40
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: pageW, height: pageH))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("QuailKeep-Report.pdf")

        let title = [NSAttributedString.Key.font: UIFont.boldSystemFont(ofSize: 24),
                     .foregroundColor: UIColor(Color(hex: "#BB7F1F"))]
        let h2 = [NSAttributedString.Key.font: UIFont.boldSystemFont(ofSize: 15),
                  .foregroundColor: UIColor(Color(hex: "#3A2E12"))]
        let body = [NSAttributedString.Key.font: UIFont.systemFont(ofSize: 12),
                    .foregroundColor: UIColor(Color(hex: "#3A2E12"))]
        let muted = [NSAttributedString.Key.font: UIFont.systemFont(ofSize: 11),
                     .foregroundColor: UIColor(Color(hex: "#6E5A2E"))]

        do {
            try renderer.writePDF(to: url) { ctx in
                ctx.beginPage()
                var y: CGFloat = margin

                "Quail Keep — Flock Report".draw(at: CGPoint(x: margin, y: y), withAttributes: title)
                y += 34
                let df = DateFormatter(); df.dateStyle = .long
                "Generated \(df.string(from: Date()))".draw(at: CGPoint(x: margin, y: y), withAttributes: muted)
                y += 26

                // Summary
                "Summary".draw(at: CGPoint(x: margin, y: y), withAttributes: h2); y += 20
                let birds = store.totalBirds()
                let eggs = store.eggsTodayTotal()
                let feed = store.feedTodayKg()
                let sres = SalesEngine.evaluate(sales: store.sales,
                                                feedKgUsed: store.feedKgUsedAllTime(),
                                                feedPricePerKg: settings.feedPricePerKg,
                                                eggsCollected: store.eggsCollectedAllTime())
                let lines = [
                    "Coveys: \(store.coveys.count)   Birds: \(birds)",
                    "Eggs today: \(eggs)   Feed today: \(String(format: "%.2f kg", feed))",
                    "Eggs collected (all time): \(store.eggsCollectedAllTime())",
                    "Revenue: \(settings.money(sres.revenue))   Feed cost: \(settings.money(sres.feedCost))   Margin: \(settings.money(sres.margin))"
                ]
                for l in lines { l.draw(at: CGPoint(x: margin, y: y), withAttributes: body); y += 16 }
                y += 10

                // Coveys
                "Coveys".draw(at: CGPoint(x: margin, y: y), withAttributes: h2); y += 20
                for c in store.coveys {
                    if y > pageH - 80 { ctx.beginPage(); y = margin }
                    let age = CycleEngine.ageDays(c)
                    let stage = CycleEngine.stage(c).title
                    let eToday = store.eggsToday(c.id)
                    let lay = LayEngine.evaluate(eggsToday: eToday, count: c.count, line: c.line).rate * 100
                    "\(c.name) — \(c.line.longTitle)".draw(at: CGPoint(x: margin, y: y), withAttributes: body); y += 15
                    "  \(c.count) birds · \(c.purpose.title) · \(c.setup.title) · \(age) d (\(stage))"
                        .draw(at: CGPoint(x: margin, y: y), withAttributes: muted); y += 14
                    "  Eggs today \(eToday) · lay \(String(format: "%.0f%%", lay)) · avg \(String(format: "%.0f g", c.avgWeightG))"
                        .draw(at: CGPoint(x: margin, y: y), withAttributes: muted); y += 18
                }
                y += 6

                // Incubation
                if !store.batches.isEmpty {
                    if y > pageH - 100 { ctx.beginPage(); y = margin }
                    "Incubation".draw(at: CGPoint(x: margin, y: y), withAttributes: h2); y += 20
                    for b in store.batches {
                        if y > pageH - 60 { ctx.beginPage(); y = margin }
                        let p = IncubationEngine.progress(b)
                        "\(b.name) — \(b.eggCount) eggs · day \(p.dayIndex)/\(p.totalDays) · \(b.status.title)"
                            .draw(at: CGPoint(x: margin, y: y), withAttributes: body); y += 16
                    }
                }
            }
            return url
        } catch { return nil }
    }
}

// MARK: - Share sheet

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
