import SwiftUI

struct ContentView: View {
    @StateObject private var speech = SpeechManager()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 18) {
                            ForEach(speech.lines.filter { !$0.english.isEmpty }) { line in
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(line.english)
                                        .font(.callout)
                                        .foregroundStyle(.secondary)
                                        .frame(maxWidth: .infinity, alignment: .leading)

                                    Text(line.persian.isEmpty ? "…" : line.persian)
                                        .font(.title3.weight(.semibold))
                                        .multilineTextAlignment(.trailing)
                                        .environment(\.layoutDirection, .rightToLeft)
                                        .frame(maxWidth: .infinity, alignment: .trailing)
                                }
                            }
                            Color.clear.frame(height: 1).id("bottom")
                        }
                        .padding()
                    }
                    .onChange(of: speech.lines) { _, _ in
                        withAnimation { proxy.scrollTo("bottom", anchor: .bottom) }
                    }
                }

                if let msg = speech.errorMessage {
                    Text(msg)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .padding(.horizontal)
                }

                Button {
                    Task {
                        if speech.isRunning { speech.stop() } else { await speech.start() }
                    }
                } label: {
                    Label(speech.isRunning ? "توقف" : "شروع ترجمه زنده",
                          systemImage: speech.isRunning ? "stop.circle.fill" : "mic.circle.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(speech.isRunning ? Color.red : Color.accentColor)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding()
            }
            .navigationTitle("ترجمه زنده")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("پاک کردن", systemImage: "trash") { speech.clear() }
                        .disabled(speech.lines.isEmpty)
                }
            }
        }
    }
}
