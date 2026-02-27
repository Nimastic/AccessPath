import SwiftUI

struct CampusBackdropView: View {
    let campusId: String

    var body: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size)

            switch campusId {
            case "kent_ridge":
                drawKentRidge(in: &context, rect: rect)
            case "utown":
                drawUTown(in: &context, rect: rect)
            default:
                drawGeneric(in: &context, rect: rect)
            }
        }
        .allowsHitTesting(false)
    }

    private func drawKentRidge(in context: inout GraphicsContext, rect: CGRect) {
        var spine = Path()
        spine.move(to: p(0.05, 0.86, rect))
        spine.addLine(to: p(0.22, 0.70, rect))
        spine.addLine(to: p(0.44, 0.53, rect))
        spine.addLine(to: p(0.68, 0.38, rect))
        spine.addLine(to: p(0.93, 0.44, rect))
        spine.addLine(to: p(0.88, 0.63, rect))
        spine.addLine(to: p(0.62, 0.71, rect))
        spine.addLine(to: p(0.36, 0.66, rect))
        spine.closeSubpath()

        context.fill(
            spine,
            with: .linearGradient(
                Gradient(colors: [Color.teal.opacity(0.24), Color.green.opacity(0.16)]),
                startPoint: p(0.1, 0.8, rect),
                endPoint: p(0.9, 0.35, rect)
            )
        )

        var district = Path()
        district.move(to: p(0.56, 0.80, rect))
        district.addLine(to: p(0.92, 0.73, rect))
        district.addLine(to: p(0.95, 0.53, rect))
        district.addLine(to: p(0.64, 0.56, rect))
        district.closeSubpath()
        context.fill(district, with: .color(Color.blue.opacity(0.12)))

        drawLabel("Computing", at: p(0.30, 0.61, rect), in: &context)
        drawLabel("Central Spine", at: p(0.56, 0.48, rect), in: &context)
        drawLabel("Science", at: p(0.68, 0.66, rect), in: &context)
        drawLabel("Business", at: p(0.84, 0.55, rect), in: &context)
    }

    private func drawUTown(in context: inout GraphicsContext, rect: CGRect) {
        var core = Path()
        core.move(to: p(0.10, 0.54, rect))
        core.addLine(to: p(0.30, 0.41, rect))
        core.addLine(to: p(0.55, 0.39, rect))
        core.addLine(to: p(0.78, 0.50, rect))
        core.addLine(to: p(0.82, 0.64, rect))
        core.addLine(to: p(0.59, 0.70, rect))
        core.addLine(to: p(0.34, 0.64, rect))
        core.closeSubpath()

        context.fill(
            core,
            with: .linearGradient(
                Gradient(colors: [Color.cyan.opacity(0.22), Color.indigo.opacity(0.13)]),
                startPoint: p(0.15, 0.58, rect),
                endPoint: p(0.80, 0.44, rect)
            )
        )

        var residences = Path()
        residences.move(to: p(0.63, 0.25, rect))
        residences.addLine(to: p(0.90, 0.30, rect))
        residences.addLine(to: p(0.88, 0.45, rect))
        residences.addLine(to: p(0.60, 0.40, rect))
        residences.closeSubpath()
        context.fill(residences, with: .color(Color.mint.opacity(0.14)))

        drawLabel("Academic Spine", at: p(0.47, 0.45, rect), in: &context)
        drawLabel("Residential", at: p(0.75, 0.30, rect), in: &context)
        drawLabel("Sports", at: p(0.70, 0.66, rect), in: &context)
    }

    private func drawGeneric(in context: inout GraphicsContext, rect: CGRect) {
        var shape = Path(roundedRect: rect.insetBy(dx: 28, dy: 28), cornerRadius: 24)
        context.fill(shape, with: .color(Color.gray.opacity(0.12)))
        drawLabel("Campus", at: p(0.50, 0.50, rect), in: &context)
    }

    private func drawLabel(_ title: String, at point: CGPoint, in context: inout GraphicsContext) {
        context.draw(
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundColor(.primary.opacity(0.65)),
            at: point
        )
    }

    private func p(_ x: CGFloat, _ y: CGFloat, _ rect: CGRect) -> CGPoint {
        CGPoint(x: rect.minX + (x * rect.width), y: rect.minY + (y * rect.height))
    }
}
