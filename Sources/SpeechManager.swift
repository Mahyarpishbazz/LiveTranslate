import Foundation
import Speech
import AVFoundation
import UIKit

struct Line: Identifiable, Equatable {
    let id = UUID()
    var english: String
    var persian: String = ""
    var isFinal: Bool = false
}

/// جعبه امن برای فرستادن بافرهای صدا از ترد صدا به request تشخیص گفتار
final class RequestBox: @unchecked Sendable {
    private let lock = NSLock()
    private var request: SFSpeechAudioBufferRecognitionRequest?

    func set(_ r: SFSpeechAudioBufferRecognitionRequest?) {
        lock.lock(); request = r; lock.unlock()
    }
    func append(_ buffer: AVAudioPCMBuffer) {
        lock.lock(); let r = request; lock.unlock()
        r?.append(buffer)
    }
}

@MainActor
final class SpeechManager: ObservableObject {
    @Published var lines: [Line] = []
    @Published var isRunning = false
    @Published var errorMessage: String?

    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private let audioEngine = AVAudioEngine()
    private let box = RequestBox()
    private let translator = Translator()

    private var task: SFSpeechRecognitionTask?
    private var restartTimer: Timer?
    private var generation = 0
    private var pending: [UUID: Task<Void, Never>] = [:]

    // MARK: دسترسی‌ها

    private func requestPermissions() async -> Bool {
        let speechOK = await withCheckedContinuation { (cont: CheckedContinuation<Bool, Never>) in
            SFSpeechRecognizer.requestAuthorization { status in
                cont.resume(returning: status == .authorized)
            }
        }
        let micOK = await AVAudioApplication.requestRecordPermission()
        return speechOK && micOK
    }

    // MARK: شروع / توقف

    func start() async {
        guard !isRunning else { return }
        guard await requestPermissions() else {
            errorMessage = "دسترسی میکروفون یا تشخیص گفتار داده نشده. از Settings فعالش کن."
            return
        }
        do {
            try beginSession()
            isRunning = true
            errorMessage = nil
            UIApplication.shared.isIdleTimerDisabled = true
        } catch {
            errorMessage = "خطا در شروع: \(error.localizedDescription)"
        }
    }

    func stop() {
        generation += 1
        restartTimer?.invalidate()
        restartTimer = nil
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        box.set(nil)
        task?.cancel()
        task = nil
        isRunning = false
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func clear() {
        pending.values.forEach { $0.cancel() }
        pending.removeAll()
        lines.removeAll()
    }

    // MARK: منطق داخلی

    private func beginSession() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .measurement,
                                options: [.defaultToSpeaker, .mixWithOthers])
        try session.setActive(true, options: .notifyOthersOnDeactivation)

        startRecognitionTask()

        let input = audioEngine.inputNode
        let format = input.outputFormat(forBus: 0)
        input.removeTap(onBus: 0)
        let box = self.box
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            box.append(buffer)
        }
        audioEngine.prepare()
        try audioEngine.start()

        // iOS تشخیص مداوم را حدود ۱ دقیقه بعد قطع می‌کند؛ هر ۵۵ ثانیه تازه‌سازی می‌کنیم
        restartTimer = Timer.scheduledTimer(withTimeInterval: 55, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.recycleTask() }
        }
    }

    private func startRecognitionTask() {
        guard let recognizer, recognizer.isAvailable else {
            errorMessage = "تشخیص گفتار انگلیسی در دسترس نیست."
            return
        }
        generation += 1
        let myGeneration = generation

        let req = SFSpeechAudioBufferRecognitionRequest()
        req.shouldReportPartialResults = true
        req.requiresOnDeviceRecognition = recognizer.supportsOnDeviceRecognition
        box.set(req)

        let line = Line(english: "")
        lines.append(line)
        let lineID = line.id

        task = recognizer.recognitionTask(with: req) { [weak self] result, error in
            Task { @MainActor in
                guard let self, self.generation == myGeneration else { return }
                if let result {
                    let text = result.bestTranscription.formattedString
                    if let i = self.lines.firstIndex(where: { $0.id == lineID }) {
                        self.lines[i].english = text
                        self.lines[i].isFinal = result.isFinal
                        self.scheduleTranslation(for: lineID, text: text, immediate: result.isFinal)
                    }
                }
                if error != nil || (result?.isFinal ?? false) {
                    if self.isRunning { self.recycleTask() }
                }
            }
        }
    }

    private func recycleTask() {
        guard isRunning else { return }
        generation += 1   // نتیجه‌های تسک قدیمی نادیده گرفته می‌شوند
        task?.cancel()
        task = nil
        box.set(nil)

        if let last = lines.last {
            if last.english.trimmingCharacters(in: .whitespaces).isEmpty {
                lines.removeLast()
            } else {
                scheduleTranslation(for: last.id, text: last.english, immediate: true)
            }
        }
        startRecognitionTask()
    }

    // MARK: ترجمه

    private func scheduleTranslation(for id: UUID, text: String, immediate: Bool) {
        pending[id]?.cancel()
        pending[id] = Task { [weak self] in
            if !immediate {
                try? await Task.sleep(nanoseconds: 600_000_000)
            }
            if Task.isCancelled { return }
            guard let translator = self?.translator else { return }
            let fa = await translator.translate(text)
            if Task.isCancelled { return }
            guard let self else { return }
            if let fa, let i = self.lines.firstIndex(where: { $0.id == id }) {
                self.lines[i].persian = fa
                self.errorMessage = nil
            } else if fa == nil {
                self.errorMessage = "ترجمه به سرور وصل نشد. اینترنت (یا VPN) گوشی را چک کن."
            }
        }
    }
}
