import AppKit
import SwiftUI

struct LiquidGlassIconView: View {
    var body: some View {
        ZStack {
            // ベーススクワークル（macOS 標準アプリアイコン比率）
            let shape = RoundedRectangle(cornerRadius: 184, style: .continuous)

            ZStack {
                // 1. 深みのある Apple 純正風グラデーションベース
                LinearGradient(
                    colors: [
                        Color(red: 0.11, green: 0.18, blue: 0.42),
                        Color(red: 0.07, green: 0.34, blue: 0.58),
                        Color(red: 0.06, green: 0.52, blue: 0.64)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                // 2. ガラス越しに透ける内部の光のオーブ（奥行き表現）
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(red: 0.38, green: 0.85, blue: 1.0).opacity(0.65),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 20,
                            endRadius: 360
                        )
                    )
                    .frame(width: 720, height: 720)
                    .offset(x: -170, y: -180)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(red: 0.45, green: 0.42, blue: 0.98).opacity(0.50),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 20,
                            endRadius: 340
                        )
                    )
                    .frame(width: 680, height: 680)
                    .offset(x: 190, y: 200)

                // 3. リキッドグラスの曲面スペキュラハイライト（上部からの光沢）
                Ellipse()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.42),
                                Color.white.opacity(0.08),
                                Color.clear
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 880, height: 500)
                    .offset(y: -250)
                    .blur(radius: 6)

                // 4. 中央のフローティング・リキッドグラス・レンズ
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.28),
                                    Color.white.opacity(0.09),
                                    Color.white.opacity(0.16)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 500, height: 500)
                        .shadow(color: .black.opacity(0.22), radius: 26, x: 0, y: 14)

                    // レンズ上部のスペキュラ弧
                    Circle()
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.85),
                                    Color.white.opacity(0.18),
                                    Color.cyan.opacity(0.35),
                                    Color.white.opacity(0.55)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 5
                        )
                        .frame(width: 500, height: 500)

                    // レンズ内側の柔らかいハイライト
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color.white.opacity(0.26),
                                    Color.clear
                                ],
                                center: UnitPoint(x: 0.35, y: 0.25),
                                startRadius: 10,
                                endRadius: 230
                            )
                        )
                        .frame(width: 480, height: 480)

                    // 中央シンボル（立体ホワイト〜アイスブルー）
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 235, weight: .semibold))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [
                                    Color.white,
                                    Color(red: 0.78, green: 0.96, blue: 1.0)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            Color.white.opacity(0.95)
                        )
                        .shadow(color: .black.opacity(0.24), radius: 14, x: 0, y: 8)
                        .offset(x: 4, y: -4)
                }
            }
            .frame(width: 824, height: 824)
            .clipShape(shape)
            // 5. アイコン外周のリキッドグラス・リムライト（屈折エッジ）
            .overlay(
                shape
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.82),
                                Color.white.opacity(0.22),
                                Color.cyan.opacity(0.35),
                                Color.white.opacity(0.45)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 6
                    )
            )
            // 6. 内側の微細なセカンドリム
            .overlay(
                shape
                    .inset(by: 4)
                    .strokeBorder(Color.white.opacity(0.18), lineWidth: 2)
            )
            .shadow(color: .black.opacity(0.38), radius: 26, x: 0, y: 16)
        }
        .frame(width: 1024, height: 1024)
        .background(Color.clear)
    }
}

@MainActor
func main() {
    let args = CommandLine.arguments
    guard args.count >= 2 else {
        fputs("Usage: swift generate_icon.swift <output_png_path>\n", stderr)
        exit(1)
    }
    let outputPath = args[1]

    // ImageRenderer を確実に動作させるため NSApplication を初期化
    _ = NSApplication.shared

    let renderer = ImageRenderer(content: LiquidGlassIconView())
    renderer.scale = 1.0

    guard let cgImage = renderer.cgImage else {
        fputs("Failed to render CGImage\n", stderr)
        exit(1)
    }

    let bitmap = NSBitmapImageRep(cgImage: cgImage)
    guard let pngData = bitmap.representation(using: .png, properties: [:]) else {
        fputs("Failed to encode PNG\n", stderr)
        exit(1)
    }

    do {
        try pngData.write(to: URL(fileURLWithPath: outputPath))
    } catch {
        fputs("Failed to write PNG: \(error)\n", stderr)
        exit(1)
    }
}

MainActor.assumeIsolated {
    main()
}
