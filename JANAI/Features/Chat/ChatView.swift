//
//  ChatView.swift
//  JANAI
//
//  Created by てんぞおおおお on 2025/08/10.
//
// Requires: None

import SwiftUI

/// A simple chat interface that allows the user to ask follow-up questions about
/// the previously looked up product. Responses are fetched via Dify.
struct ChatView: View {
    @EnvironmentObject private var environment: AppEnvironment
    let janCode: String
    @State private var userInput: String = ""
    @State private var messages: [ChatMessage] = []
    @State private var isSending: Bool = false
    @State private var alert: AlertItem?
    
    var body: some View {
        VStack {
            List(messages) { message in
                HStack(alignment: .top) {
                    Text(message.role == .user ? "あなた:" : "AI:")
                        .fontWeight(.bold)
                    Text(message.text)
                        .multilineTextAlignment(.leading)
                }
            }
            .listStyle(.plain)
            HStack {
                TextField("質問を入力", text: $userInput)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                Button(action: send) {
                    if isSending {
                        ProgressView()
                    } else {
                        Text("送信")
                    }
                }
                .disabled(userInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSending)
            }
            .padding()
        }
        .navigationTitle("チャット")
        .alert(item: $alert) { alertItem in
            Alert(title: Text("エラー"), message: Text(alertItem.message), dismissButton: .default(Text("OK")))
        }
    }
    
    /// Sends the user's query to Dify and appends both user and AI messages to the chat.
    private func send() {
        let trimmed = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let userMessage = ChatMessage(role: .user, text: trimmed, date: Date())
        messages.append(userMessage)
        userInput = ""
        Task {
            isSending = true
            do {
                let reply = try await environment.difyClient.sendQuery(jan: janCode, query: trimmed)
                let aiMessage = ChatMessage(role: .assistant, text: reply, date: Date())
                messages.append(aiMessage)
            } catch {
                alert = AlertItem(message: error.localizedDescription)
            }
            isSending = false
        }
    }
}
