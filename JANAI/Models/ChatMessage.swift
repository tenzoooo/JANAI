//
//  ChatMessage.swift
//  JANAI
//
//  Created by てんぞおおおお on 2025/08/10.
//
// Requires: None

import Foundation

/// Represents a single message in the chat, either from the user or the assistant.
struct ChatMessage: Identifiable {
    enum Role {
        case user
        case assistant
    }
    
    let id = UUID()
    let role: Role
    let text: String
    let date: Date
}
