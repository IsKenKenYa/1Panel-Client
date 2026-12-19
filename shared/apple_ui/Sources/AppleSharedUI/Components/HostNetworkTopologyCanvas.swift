import SwiftUI

/// 主机网络拓扑可视化画布：绘制主机核心节点、网卡接口节点与路由连线，支持点选网卡高亮。
public struct HostNetworkTopologyCanvas: View {
    public let overview: HostNetworkOverview
    public let routeCheckResults: [String: HostNetworkRouteCheckResult]
    public let selectedInterfaceName: String?
    public let onSelectInterface: (String) -> Void

    public init(
        overview: HostNetworkOverview,
        routeCheckResults: [String: HostNetworkRouteCheckResult],
        selectedInterfaceName: String?,
        onSelectInterface: @escaping (String) -> Void
    ) {
        self.overview = overview
        self.routeCheckResults = routeCheckResults
        self.selectedInterfaceName = selectedInterfaceName
        self.onSelectInterface = onSelectInterface
    }

    public var body: some View {
        let interfaces = overview.interfaces
        let routes = overview.routes
        let canvasHeight = max(220, CGFloat(max(interfaces.count, routes.prefix(8).count)) * 56 + 48)

        ScrollView(.horizontal, showsIndicators: false) {
            ZStack {
                Canvas { context, size in
                    drawConnections(context: context, size: size, interfaces: interfaces, routes: routes)
                }

                HStack(alignment: .center, spacing: 36) {
                    hostNode
                    VStack(spacing: SemanticColors.spacingSm) {
                        ForEach(interfaces) { iface in
                            interfaceNode(iface)
                        }
                    }
                    VStack(spacing: SemanticColors.spacingSm) {
                        ForEach(Array(routes.prefix(8))) { route in
                            routeNode(route)
                        }
                    }
                }
                .padding(.horizontal, SemanticColors.spacingLg)
                .padding(.vertical, SemanticColors.spacingMd)
            }
            .frame(minWidth: 520, minHeight: canvasHeight)
        }
        .background(SemanticColors.surface)
        .clipShape(RoundedRectangle(cornerRadius: SemanticColors.radiusMd, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: SemanticColors.radiusMd, style: .continuous)
                .stroke(SemanticColors.border, lineWidth: 0.75)
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
    }

    private var hostNode: some View {
        VStack(spacing: SemanticColors.spacingXs) {
            Image(systemName: "server.rack")
                .font(.title2)
                .foregroundStyle(SemanticColors.info)
            Text(overview.persistence.os.isEmpty ? "Host" : overview.persistence.os.uppercased())
                .font(.caption.weight(.semibold))
            StatusBadge(
                text: overview.persistence.supported ? "Persist" : "Volatile",
                color: overview.persistence.supported ? SemanticColors.success : SemanticColors.warning
            )
        }
        .padding(SemanticColors.spacingMd)
        .frame(width: 112)
        .background(SemanticColors.background)
        .clipShape(RoundedRectangle(cornerRadius: SemanticColors.radiusSm, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: SemanticColors.radiusSm, style: .continuous)
                .stroke(SemanticColors.info.opacity(0.6), lineWidth: 1.2)
        )
    }

    private func interfaceNode(_ iface: HostNetworkInterface) -> some View {
        let isSelected = selectedInterfaceName == iface.name
        let tone = iface.isUp ? SemanticColors.success : SemanticColors.neutral
        return Button {
            onSelectInterface(iface.name)
        } label: {
            HStack(spacing: SemanticColors.spacingSm) {
                Circle()
                    .fill(tone)
                    .frame(width: 8, height: 8)
                VStack(alignment: .leading, spacing: 2) {
                    Text(iface.name)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(iface.addresses.first?.address ?? "No IP")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                Text("\(iface.addresses.count)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, SemanticColors.spacingSm)
            .padding(.vertical, 6)
            .frame(width: 164, alignment: .leading)
            .background(SemanticColors.background)
            .clipShape(RoundedRectangle(cornerRadius: SemanticColors.radiusSm, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: SemanticColors.radiusSm, style: .continuous)
                    .stroke(isSelected ? SemanticColors.info : tone.opacity(0.55), lineWidth: isSelected ? 1.8 : 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(iface.name), \(iface.isUp ? "up" : "down"), \(iface.addresses.count) addresses")
    }

    private func routeNode(_ route: HostNetworkRoute) -> some View {
        let check = routeCheckResults[route.id]
        let tone: Color = {
            if let check {
                if check.skipped { return SemanticColors.neutral }
                return check.reachable ? SemanticColors.success : SemanticColors.danger
            }
            return route.readOnly ? SemanticColors.neutral : SemanticColors.info
        }()
        return HStack(spacing: SemanticColors.spacingXs) {
            Image(systemName: check?.reachable == true ? "checkmark.circle.fill" : (check?.failed == true ? "xmark.circle.fill" : "point.topleft.down.curvedto.point.bottomright.up"))
                .font(.caption2)
                .foregroundStyle(tone)
            VStack(alignment: .leading, spacing: 1) {
                Text(route.destination)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(route.gateway ?? route.interface ?? route.table)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 2)
        }
        .padding(.horizontal, SemanticColors.spacingSm)
        .padding(.vertical, 5)
        .frame(width: 156, alignment: .leading)
        .background(SemanticColors.background)
        .clipShape(RoundedRectangle(cornerRadius: SemanticColors.radiusSm, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: SemanticColors.radiusSm, style: .continuous)
                .stroke(tone.opacity(0.5), lineWidth: 1)
        )
        .accessibilityLabel("Route \(route.destination)")
    }

    private func drawConnections(
        context: GraphicsContext,
        size: CGSize,
        interfaces: [HostNetworkInterface],
        routes: [HostNetworkRoute]
    ) {
        let hostRight = CGPoint(x: 16 + 112, y: size.height / 2)
        let ifaceLeftX: CGFloat = 16 + 112 + 36
        let ifaceRightX: CGFloat = ifaceLeftX + 164
        let routeLeftX: CGFloat = ifaceRightX + 36
        let visibleRoutes = Array(routes.prefix(8))

        let ifaceYs: [String: CGFloat] = Dictionary(uniqueKeysWithValues: interfaces.enumerated().map { index, iface in
            let spacing = size.height / CGFloat(max(interfaces.count + 1, 2))
            return (iface.name, spacing * CGFloat(index + 1))
        })

        for iface in interfaces {
            guard let y = ifaceYs[iface.name] else { continue }
            var path = Path()
            let end = CGPoint(x: ifaceLeftX, y: y)
            path.move(to: hostRight)
            path.addCurve(
                to: end,
                control1: CGPoint(x: hostRight.x + 18, y: hostRight.y),
                control2: CGPoint(x: end.x - 18, y: end.y)
            )
            let tone = iface.isUp ? SemanticColors.success.opacity(0.65) : SemanticColors.neutral.opacity(0.45)
            let style = StrokeStyle(lineWidth: selectedInterfaceName == iface.name ? 2.2 : 1.4)
            context.stroke(path, with: .color(tone), style: style)
        }

        let routeSpacing = size.height / CGFloat(max(visibleRoutes.count + 1, 2))
        for (index, route) in visibleRoutes.enumerated() {
            let startY = route.interface.flatMap { ifaceYs[$0] } ?? (size.height / 2)
            let start = CGPoint(x: ifaceRightX, y: startY)
            let end = CGPoint(x: routeLeftX, y: routeSpacing * CGFloat(index + 1))
            var path = Path()
            path.move(to: start)
            path.addCurve(
                to: end,
                control1: CGPoint(x: start.x + 18, y: start.y),
                control2: CGPoint(x: end.x - 18, y: end.y)
            )
            let check = routeCheckResults[route.id]
            let color: Color = {
                if let check {
                    return check.reachable ? SemanticColors.success.opacity(0.8) : SemanticColors.danger.opacity(0.8)
                }
                return route.readOnly ? SemanticColors.neutral.opacity(0.35) : SemanticColors.info.opacity(0.55)
            }()
            let dash: [CGFloat] = route.readOnly ? [4, 3] : []
            context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 1.3, dash: dash))
        }
    }

    private var accessibilitySummary: String {
        "Network topology with \(overview.interfaces.count) interfaces and \(overview.routes.count) routes"
    }
}
