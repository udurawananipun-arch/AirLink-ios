import SwiftUI
import GCDWebServer

@MainActor
final class AirLinkServer: ObservableObject {
    @Published var isRunning = false
    @Published var address = "Not running"
    @Published var status = "Ready"
    @Published var pin = String(format: "%06d", Int.random(in: 0...999999))

    private let server = GCDWebServer()

    func start() {
        guard !server.isRunning else { return }
        configureRoutes()
        do {
            try server.start(options: [
                GCDWebServerOption_Port: 8080,
                GCDWebServerOption_BindToLocalhost: false,
                GCDWebServerOption_AutomaticallySuspendInBackground: false
            ])
            let ip = Self.localWiFiAddress() ?? "Find iPhone IP in Wi-Fi settings"
            address = "http://\(ip):\(server.port)"
            isRunning = true
            status = "Waiting for laptop connection"
        } catch {
            status = "Could not start server: \(error.localizedDescription)"
        }
    }

    func stop() {
        server.stop()
        isRunning = false
        address = "Not running"
        status = "Server stopped"
    }

    private func configureRoutes() {
        server.removeAllHandlers()

        server.addHandler(forMethod: "GET", path: "/", request: GCDWebServerRequest.self) { [weak self] _ in
            guard let self,
                  let url = Bundle.main.url(forResource: "index", withExtension: "html"),
                  let html = try? Data(contentsOf: url) else {
                return GCDWebServerResponse(statusCode: 500)
            }
            let response = GCDWebServerDataResponse(data: html, contentType: "text/html; charset=utf-8")
            response?.setValue("no-store", forAdditionalHeader: "Cache-Control")
            return response
        }

        server.addHandler(forMethod: "GET", path: "/api/files", request: GCDWebServerRequest.self) { [weak self] request in
            guard let self, self.authorized(request) else { return GCDWebServerResponse(statusCode: 401) }
            let items = self.savedFiles().map { ["name": $0.lastPathComponent] }
            let data = (try? JSONSerialization.data(withJSONObject: items)) ?? Data("[]".utf8)
            return GCDWebServerDataResponse(data: data, contentType: "application/json")
        }

        server.addHandler(forMethod: "POST", path: "/api/upload", request: GCDWebServerDataRequest.self) { [weak self] request in
            guard let self, self.authorized(request) else { return GCDWebServerResponse(statusCode: 401) }
            guard let upload = request as? GCDWebServerDataRequest,
                  let name = request.query?["name"],
                  !name.isEmpty,
                  !name.contains("/"),
                  !name.contains("\\") else {
                return GCDWebServerResponse(statusCode: 400)
            }
            let safeName = Self.safeFilename(name)
            let destination = self.documentsDirectory().appendingPathComponent(safeName)
            do {
                try upload.data.write(to: destination, options: .atomic)
                return GCDWebServerDataResponse(json: ["ok": true, "name": safeName])
            } catch {
                return GCDWebServerResponse(statusCode: 500)
            }
        }

        server.addHandler(forMethod: "GET", path: "/api/download", request: GCDWebServerRequest.self) { [weak self] request in
            guard let self, self.authorized(request),
                  let name = request.query?["name"] else { return GCDWebServerResponse(statusCode: 401) }
            let file = self.documentsDirectory().appendingPathComponent(Self.safeFilename(name))
            guard FileManager.default.fileExists(atPath: file.path) else {
                return GCDWebServerResponse(statusCode: 404)
            }
            return GCDWebServerFileResponse(file: file.path, isAttachment: true)
        }
    }

    private func authorized(_ request: GCDWebServerRequest) -> Bool {
        // PIN is passed as a query parameter by the simple web client.
        return request.query?["pin"] == pin
    }

    private func documentsDirectory() -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    private func savedFiles() -> [URL] {
        (try? FileManager.default.contentsOfDirectory(at: documentsDirectory(),
                                                     includingPropertiesForKeys: nil)) ?? []
    }

    private static func safeFilename(_ name: String) -> String {
        let cleaned = name.replacingOccurrences(of: "..", with: "_")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "\\", with: "_")
        return String(cleaned.prefix(180))
    }

    private static func localWiFiAddress() -> String? {
        var address: String?
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else { return nil }
        defer { freeifaddrs(ifaddr) }

        for ptr in sequence(first: firstAddr, next: { $0.pointee.ifa_next }) {
            let interface = ptr.pointee
            let name = String(cString: interface.ifa_name)
            guard name == "en0", interface.ifa_addr.pointee.sa_family == UInt8(AF_INET) else { continue }
            var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            let result = getnameinfo(interface.ifa_addr,
                                     socklen_t(interface.ifa_addr.pointee.sa_len),
                                     &hostname, socklen_t(hostname.count),
                                     nil, 0, NI_NUMERICHOST)
            if result == 0 { address = String(cString: hostname) }
        }
        return address
    }
}

struct ContentView: View {
    @StateObject private var service = AirLinkServer()

    var body: some View {
        NavigationStack {
            VStack(spacing: 22) {
                Image(systemName: "dot.radiowaves.left.and.right")
                    .font(.system(size: 58))
                    .foregroundStyle(.blue)
                Text("AirLink")
                    .font(.largeTitle.bold())
                Text("Transfer files over your local Wi‑Fi")
                    .foregroundStyle(.secondary)

                VStack(alignment: .leading, spacing: 12) {
                    Label(service.isRunning ? "Server is running" : "Server is stopped",
                          systemImage: service.isRunning ? "checkmark.circle.fill" : "wifi.slash")
                        .foregroundStyle(service.isRunning ? .green : .secondary)
                    Text(service.address)
                        .font(.system(.headline, design: .monospaced))
                        .textSelection(.enabled)
                    HStack {
                        Text("Connection PIN")
                        Spacer()
                        Text(service.pin)
                            .font(.title2.monospaced().bold())
                            .textSelection(.enabled)
                    }
                    Text(service.status)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18))

                Button {
                    service.isRunning ? service.stop() : service.start()
                } label: {
                    Text(service.isRunning ? "Stop Server" : "Start Server")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                }
                .buttonStyle(.borderedProminent)
                .tint(service.isRunning ? .red : .blue)

                Text("Keep AirLink open while transferring. Connect your laptop and iPhone to the same Wi‑Fi.")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
        }
        .onDisappear { service.stop() }
    }
}
