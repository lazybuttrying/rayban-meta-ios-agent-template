import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem {
                    Label("Home", systemImage: "eyeglasses")
                }

            InboxView()
                .tabItem {
                    Label("Inbox", systemImage: "tray")
                }

            HistoryView()
                .tabItem {
                    Label("History", systemImage: "clock")
                }

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
        }
    }
}

private struct HomeView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    statusCard
                    modePicker
                    questionField
                    runButton
                    responseCard
                    pendingActionCard
                }
                .padding()
            }
            .navigationTitle("Glasses Agent")
        }
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(model.connectionState.label, systemImage: "eyeglasses")
                .font(.headline)
            Text(model.state.label)
                .font(.title3)
                .accessibilityLabel("Current state: \(model.state.label)")
            Text("Displayless glasses only. The iPhone app owns state, tools, and confirmation.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var modePicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Mode")
                .font(.headline)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(AssistantMode.allCases) { mode in
                    Button {
                        model.mode = mode
                    } label: {
                        Label(mode.title, systemImage: mode.systemImage)
                            .frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.bordered)
                    .tint(model.mode == mode ? .accentColor : .secondary)
                    .accessibilityAddTraits(model.mode == mode ? [.isSelected] : [])
                }
            }
        }
    }

    private var questionField: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Question")
                .font(.headline)
            TextField("Ask about the scene", text: $model.question, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(2...4)
            Text("Leave this empty to use the speech input service.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var runButton: some View {
        Button {
            model.startRun()
        } label: {
            Label(
                model.state.isRunning ? "Cancel" : "Ask Glasses",
                systemImage: model.state.isRunning ? "xmark.circle" : "mic.circle"
            )
            .font(.title3.bold())
            .frame(maxWidth: .infinity, minHeight: 56)
        }
        .buttonStyle(.borderedProminent)
        .accessibilityHint("Starts listening, captures one photo, and speaks a short answer.")
    }

    @ViewBuilder
    private var responseCard: some View {
        if let response = model.lastResponse {
            VStack(alignment: .leading, spacing: 8) {
                Text("Spoken answer")
                    .font(.headline)
                Text(response.spoken)
                    .font(.body)
                Text(response.detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("Confidence: \(response.confidence, format: .percent.precision(.fractionLength(0)))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }

    @ViewBuilder
    private var pendingActionCard: some View {
        if let action = model.pendingAction {
            VStack(alignment: .leading, spacing: 12) {
                Label("Confirmation needed", systemImage: "exclamationmark.shield")
                    .font(.headline)
                Text(action.summary)
                HStack {
                    Button("Approve") {
                        Task { await model.confirmPendingAction() }
                    }
                    .buttonStyle(.borderedProminent)

                    Button("Reject", role: .destructive) {
                        model.rejectPendingAction()
                    }
                    .buttonStyle(.bordered)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(.yellow.opacity(0.15), in: RoundedRectangle(cornerRadius: 16))
        }
    }
}

private struct InboxView: View {
    @EnvironmentObject private var model: AppModel
    @State private var source = "Manual"
    @State private var sender = ""
    @State private var text = ""

    var body: some View {
        NavigationStack {
            List {
                Section("Add item") {
                    TextField("Source", text: $source)
                    TextField("Sender", text: $sender)
                    TextField("Text", text: $text, axis: .vertical)
                        .lineLimit(2...5)
                    Button("Add to Inbox") {
                        model.inboxStore.add(source: source, sender: sender, text: text)
                        text = ""
                    }
                    Button("Speak Digest") {
                        model.speakInboxDigest()
                    }
                }

                Section("Items") {
                    ForEach(model.inboxStore.items) { item in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(item.sender)
                                .font(.headline)
                            Text(item.text)
                            if let result = model.inboxStore.results[item.id] {
                                Text("\(result.decision.label), score \(result.score)")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                if !result.reasons.isEmpty {
                                    Text(result.reasons.joined(separator: ", "))
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .swipeActions {
                            Button("Delete", role: .destructive) {
                                model.inboxStore.remove(item)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Inbox")
        }
    }
}

private struct HistoryView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        NavigationStack {
            List {
                if model.history.isEmpty {
                    Text("No history yet.")
                        .foregroundStyle(.secondary)
                }

                ForEach(model.history) { record in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(record.mode.title)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(record.question)
                            .font(.headline)
                        Text(record.spoken)
                        Text(record.detail)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .swipeActions {
                        Button("Delete", role: .destructive) {
                            model.deleteHistoryRecord(record)
                        }
                    }
                }
            }
            .navigationTitle("History")
            .toolbar {
                if !model.history.isEmpty {
                    Button("Clear", role: .destructive) {
                        model.clearHistory()
                    }
                }
            }
        }
    }
}

private struct SettingsView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        NavigationStack {
            Form {
                Section("Privacy") {
                    Toggle("Store photos in history", isOn: $model.storePhotosInHistory)
                    Toggle("Confirm local writes", isOn: $model.confirmLocalWrites)
                }

                Section("Speech") {
                    VStack(alignment: .leading) {
                        Text("Speech rate")
                        Slider(value: $model.speechRate, in: 0.35...0.65)
                    }
                }

                Section("Tools") {
                    ForEach(ToolCatalog.definitions, id: \.name) { definition in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(definition.name)
                                .font(.headline)
                            Text("\(definition.summary). Safety: \(definition.safety.rawValue).")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section("Saved notes") {
                    if model.toolExecutor.notes.isEmpty {
                        Text("No notes saved yet.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(model.toolExecutor.notes) { note in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(note.title)
                                .font(.headline)
                            Text(note.body)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }
}
