// WindyRadarView.swift
// Alternative radar source: Windy's free, key-less consumer embed widget
// (embed.windy.com/embed2.html — distinct from Windy's paid api.windy.com
// developer SDK). Displays Windy's own radar layer and timeline; this app
// has no control over its data or UI beyond the URL's query parameters.
// Windy's German radar layer is itself sourced from nowcast.de/DWD, so this
// is a presentation alternative to the native DWD view, not a different
// underlying data source.
import SwiftUI
import WebKit
import CoreLocation

enum RadarSource: String, CaseIterable, Identifiable {
    case dwd
    case windy

    var id: String { rawValue }

    var label: String {
        switch self {
        case .dwd: return "DWD"
        case .windy: return "Windy"
        }
    }
}

struct WindyRadarView: UIViewRepresentable {
    let coordinate: CLLocationCoordinate2D
    var zoom: Int = 9

    private var embedURL: URL? {
        var components = URLComponents(string: "https://embed.windy.com/embed2.html")
        components?.queryItems = [
            URLQueryItem(name: "lat", value: String(coordinate.latitude)),
            URLQueryItem(name: "lon", value: String(coordinate.longitude)),
            URLQueryItem(name: "zoom", value: String(zoom)),
            URLQueryItem(name: "overlay", value: "radar"),
            URLQueryItem(name: "product", value: "radar"),
            URLQueryItem(name: "level", value: "surface"),
            URLQueryItem(name: "calendar", value: "now"),
        ]
        return components?.url
    }

    final class Coordinator {
        var loadedCoordinate: CLLocationCoordinate2D?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.scrollView.isScrollEnabled = false
        webView.isOpaque = false
        webView.backgroundColor = .black
        load(into: webView, coordinator: context.coordinator)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        // Reload only when the location actually moved — Windy's own
        // zoom/pan state inside the widget shouldn't reset on every
        // unrelated SwiftUI re-render.
        if let loaded = context.coordinator.loadedCoordinate,
           abs(loaded.latitude - coordinate.latitude) < 0.01,
           abs(loaded.longitude - coordinate.longitude) < 0.01 {
            return
        }
        load(into: webView, coordinator: context.coordinator)
    }

    private func load(into webView: WKWebView, coordinator: Coordinator) {
        guard let embedURL else { return }
        coordinator.loadedCoordinate = coordinate
        webView.load(URLRequest(url: embedURL))
    }
}
