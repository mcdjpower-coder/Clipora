import Foundation
@preconcurrency import AVFoundation
import YouTubeKit

struct Problem: LocalizedError {
    let errorDescription: String?
    init(_ text: String) { errorDescription = text }
}

final class Transfer: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    private let config = URLSessionConfiguration.ephemeral
    private lazy var session = URLSession(configuration: config, delegate: self, delegateQueue: nil)
    private let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    private var exporter: AVAssetExportSession?
    private let lock = NSLock()
    var update: (String, Float?) -> Void = { _,_ in }
    private let ua = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/604.1"

    static func secure(_ url: URL) -> Bool {
        url.scheme?.lowercased() == "https" && !(url.host ?? "").isEmpty && url.user == nil && url.password == nil
    }
    static func link(_ text: String) throws -> URL {
        let input = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let hit = input.range(of: #"https://[^\s<>"“”]+"#, options: [.regularExpression,.caseInsensitive]),
           let url = URL(string: String(input[hit]).trimmingCharacters(in: CharacterSet(charactersIn: ".,;)!"))), secure(url) {
            return url
        }
        throw Problem("Füge einen gültigen HTTPS-Link ein.")
    }
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(request.url.map(Self.secure) == true ? request : nil)
    }
    func cancel() {
        session.invalidateAndCancel()
        lock.lock(); exporter?.cancelExport(); lock.unlock()
    }
    private func fetch(_ url: URL, name: String, origin: URL? = nil, page: Bool = false) async throws -> (URL,HTTPURLResponse) {
        try Task.checkCancellation()
        guard Self.secure(url) else { throw Problem("Die Quelle bietet keine sichere Verbindung an.") }
        var request = URLRequest(url: url, timeoutInterval: 40)
        if page || origin != nil { request.setValue(ua, forHTTPHeaderField: "User-Agent") }
        if let origin = origin { request.setValue(origin.absoluteString, forHTTPHeaderField: "Referer") }
        let target = folder.appendingPathComponent(name)
        return try await withCheckedThrowingContinuation { continuation in
            var monitor: NSKeyValueObservation?
            let task = session.downloadTask(with: request) { file, response, error in
                monitor?.invalidate()
                if let error = error { continuation.resume(throwing: error); return }
                guard let response = response as? HTTPURLResponse, (200...299).contains(response.statusCode), let file = file else {
                    continuation.resume(throwing: Problem("Der Anbieter hat die Datei nicht freigegeben. Prüfe den Link oder versuche es später.")); return
                }
                do {
                    try FileManager.default.moveItem(at: file, to: target)
                    continuation.resume(returning: (target,response))
                } catch { continuation.resume(throwing: error) }
            }
            monitor = task.progress.observe(\.fractionCompleted,options:[.new]) { [weak self] progress,_ in
                guard progress.totalUnitCount > 0 else { return }
                self?.update(name.contains("audio") ? "Ton wird geladen" : "Video wird geladen",Float(progress.fractionCompleted))
            }
            task.resume()
        }
    }
    static func match(_ pattern: String, in text: String) -> String? {
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive,.dotMatchesLineSeparators]),
              let m = re.firstMatch(in: text,range: NSRange(text.startIndex...,in: text)),
              let r = Range(m.range(at: 1),in: text) else { return nil }
        return String(text[r])
    }
    private static func downloadable(_ item: [String:Any]) -> Bool {
        guard item["privateItem"] as? Bool != true, item["isProhibited"] as? Bool != true else { return false }
        let controls = item["video_control"] as? [String:Any] ?? item["videoControl"] as? [String:Any]
        if let allow = controls?["allow_download"] as? Bool ?? controls?["allowDownload"] as? Bool { return allow }
        let author = item["author"] as? [String:Any]
        return author?["downloadSetting"] as? Int == 0
    }
    static func source(_ html: String, base: URL) throws -> URL {
        let host = base.host?.lowercased() ?? ""
        if host == "tiktok.com" || host.hasSuffix(".tiktok.com") {
            guard let body = match(#"<script[^>]+id=["']__UNIVERSAL_DATA_FOR_REHYDRATION__["'][^>]*>(.*?)</script>"#,in:html),
                  let data = try? JSONSerialization.jsonObject(with: Data(body.utf8)) as? [String:Any],
                  let scope = data["__DEFAULT_SCOPE__"] as? [String:Any],
                  let detail = scope["webapp.video-detail"] as? [String:Any],
                  let info = detail["itemInfo"] as? [String:Any],
                  let item = info["itemStruct"] as? [String:Any],
                  downloadable(item),
                  let video = item["video"] as? [String:Any], let address = video["downloadAddr"] as? String,
                  let url = URL(string: address), secure(url) else {
                throw Problem("TikTok liefert keinen freigegebenen Download. Prüfe in TikTok, ob „Video speichern“ verfügbar ist.")
            }
            return url
        }
        for pattern in [#"<(?:video|source)\b[^>]*?\ssrc=["']([^"']+)["']"#,
                        #"<meta\b[^>]*property=["']og:video(?::url|:secure_url)?["'][^>]*content=["']([^"']+)["']"#] {
            if let value = match(pattern,in: html)?.replacingOccurrences(of:"&amp;",with:"&"),
               let url = URL(string:value,relativeTo:base)?.absoluteURL, secure(url) { return url }
        }
        throw Problem("Keine direkte Videodatei gefunden. Probiere einen freigegebenen MP4-Link.")
    }
    private func youtube(_ url: URL, limit: Int) async throws -> (URL,URL?) {
        let id = (url.host?.lowercased() == "youtu.be" || url.path.contains("/shorts/") || url.path.contains("/embed/"))
            ? url.lastPathComponent : URLComponents(url:url,resolvingAgainstBaseURL:false)?.queryItems?.first(where:{$0.name=="v"})?.value
        guard let id = id, id.range(of:"^[A-Za-z0-9_-]{11}$",options:.regularExpression) != nil else {
            throw Problem("Füge den Link zu einem einzelnen YouTube-Video ein.")
        }
        let streams = try await YouTube(videoID:id, methods:[.local]).streams
        let audio = streams.filterAudioOnly().filter { $0.fileExtension == .m4a }.highestAudioBitrateStream()
        let choices = streams.filter { $0.includesVideoTrack && $0.fileExtension == .mp4 && $0.isNativelyPlayable &&
            ($0.videoResolution ?? 0) <= limit && ($0.includesAudioTrack || audio != nil) }
        guard let best = choices.highestResolutionStream() else { throw Problem("YouTube bietet keine passende MP4-Qualität an.") }
        try await best.waitUntilAvailable()
        let main = try await fetch(best.url,name:"video.mp4").0
        if !best.includesAudioTrack, let audio = audio {
            try await audio.waitUntilAvailable()
            return (main,try await fetch(audio.url,name:"audio.m4a").0)
        }
        return (main,nil)
    }
    private func export(_ input: AVAsset, to output: URL, audioOnly: Bool) async throws {
        guard let job = AVAssetExportSession(asset:input,presetName:audioOnly ? AVAssetExportPresetAppleM4A : AVAssetExportPresetPassthrough) else {
            throw Problem("Dieses Format kann nicht verarbeitet werden.")
        }
        job.outputURL = output
        job.outputFileType = audioOnly ? .m4a : .mp4
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void,Error>) in
            lock.lock(); exporter = job; lock.unlock()
            job.exportAsynchronously {
                if job.status == .completed { continuation.resume() }
                else { continuation.resume(throwing: job.error ?? Problem("Datei konnte nicht gespeichert werden.")) }
            }
        }
    }
    func run(_ url: URL, limit: Int, audioOnly: Bool) async throws -> URL {
        let fm = FileManager.default
        config.timeoutIntervalForResource = 3600
        try fm.createDirectory(at:folder,withIntermediateDirectories:true)
        defer { session.finishTasksAndInvalidate(); try? fm.removeItem(at:folder) }
        let host = url.host?.lowercased() ?? ""
        let video: URL
        var sound: URL?
        var ext = "mp4"
        if host == "youtu.be" || host == "youtube.com" || host.hasSuffix(".youtube.com") {
            update("YouTube-Link wird geprüft …",nil)
            (video,sound) = try await youtube(url,limit:limit)
        } else {
            update("Link wird geprüft …",nil)
            var (file,response) = try await fetch(url,name:"source",page:true)
            if response.mimeType?.contains("html") == true {
                guard let n = try file.resourceValues(forKeys:[.fileSizeKey]).fileSize, n < 8000000 else { throw Problem("Die Seite ist zu groß.") }
                let base = response.url ?? url
                let media = try Self.source(String(contentsOf:file,encoding:.utf8),base:base)
                (file,response) = try await fetch(media,name:"media",origin:base)
            }
            if response.mimeType == "video/quicktime" || response.url?.pathExtension.lowercased() == "mov" { ext = "mov" }
            video = folder.appendingPathComponent("clip."+ext)
            try fm.moveItem(at:file,to:video)
        }
        try Task.checkCancellation()
        update("Datei wird geprüft …",nil)
        let asset = AVURLAsset(url:video)
        guard let picture = asset.tracks(withMediaType:.video).first, asset.isPlayable, !asset.hasProtectedContent else {
            throw Problem("Keine abspielbare Videodatei. Versuche ein ungeschütztes MP4- oder MOV-Video.")
        }
        let docs = fm.urls(for:.documentDirectory,in:.userDomainMask)[0]
        let suffix = audioOnly ? "m4a" : ext
        let result = docs.appendingPathComponent("Clipora-\(Int(Date().timeIntervalSince1970))-\(UUID().uuidString.prefix(4))."+suffix)
        let temp = folder.appendingPathComponent("output."+suffix)
        if let sound = sound {
            let audio = AVURLAsset(url:sound)
            guard let track = audio.tracks(withMediaType:.audio).first else { throw Problem("Die Tonspur fehlt.") }
            if audioOnly { try fm.moveItem(at:sound,to:temp) }
            else {
                let mix = AVMutableComposition()
                let range = CMTimeRange(start:.zero,duration:CMTimeMinimum(asset.duration,audio.duration))
                try mix.insertTimeRange(range,of:asset,at:.zero)
                mix.tracks(withMediaType:.video).first?.preferredTransform = picture.preferredTransform
                guard let a = mix.addMutableTrack(withMediaType:.audio,preferredTrackID:kCMPersistentTrackID_Invalid) else { throw Problem("Tonspur nicht verfügbar.") }
                try a.insertTimeRange(range,of:track,at:.zero)
                try await export(mix,to:temp,audioOnly:false)
            }
        } else if audioOnly {
            guard !asset.tracks(withMediaType:.audio).isEmpty else { throw Problem("Dieses Video enthält keinen Ton.") }
            try await export(asset,to:temp,audioOnly:true)
        } else { try fm.moveItem(at:video,to:temp) }
        try Task.checkCancellation()
        try fm.moveItem(at:temp,to:result)
        return result
    }
}

