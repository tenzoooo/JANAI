//
//  HomeView.swift
//  JANAI
//
//  Created by てんぞおおおお on 2025/08/10.
//
// Requires: None (uses AppEnvironment via EnvironmentObject)

import SwiftUI

/// Represents a simple alert that can be shown from the view model.
struct AlertItem: Identifiable {
    let id = UUID()
    let message: String
}

/// View model for the `HomeView`. Handles user input, validation and API calls.
@MainActor
final class HomeViewModel: ObservableObject {
    /// The JAN code input by the user or scanner.
    @Published var janCode: String = "" {
        didSet { janCode = janCode.trimmingCharacters(in: .whitespacesAndNewlines) }
    }
    /// Flag indicating whether a network request is in progress.
    @Published var isSending: Bool = false
    /// Optional alert to display errors to the user.
    @Published var alert: AlertItem?
    
    /// Whether the current JAN code satisfies the expected format (EAN-13 or EAN-8).
    var isValid: Bool {
        let patterns = ["^[0-9]{13}$", "^[0-9]{8}$"]
        return patterns.contains(where: { janCode.range(of: $0, options: .regularExpression) != nil })
    }
    /// Camera permission check placeholder. You could extend this to request permission.
    var canUseCamera: Bool { true }
}

/// The entry screen where users can type or scan a JAN code and send it to Dify.
struct HomeView: View {
    @EnvironmentObject private var environment: AppEnvironment
    @StateObject private var viewModel = HomeViewModel()
    @State private var showScanner = false
    @State private var navigateToSummary = false
    @State private var summaryText: String?
    @State private var summaryJanCode: String?
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                TextField("JANコード", text: $viewModel.janCode)
                    .keyboardType(.numberPad)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding(.horizontal)
                
                HStack(spacing: 16) {
                    Button(action: { showScanner = true }) {
                        Text("スキャン")
                    }
                    .disabled(!viewModel.canUseCamera)
                    .buttonStyle(.bordered)
                    
                    Button(action: sendJan) {
                        if viewModel.isSending {
                            ProgressView()
                        } else {
                            Text("送信")
                        }
                    }
                    .disabled(!viewModel.isValid || viewModel.isSending)
                    .buttonStyle(.borderedProminent)
                }
                .padding(.horizontal)
                
                Spacer()
                
                // Hidden navigation link triggered programmatically.
                NavigationLink(
                    destination: {
                        if let jan = summaryJanCode, let text = summaryText {
                            ProductSummaryView(janCode: jan, summaryText: text)
                        } else {
                            EmptyView()
                        }
                    },
                    isActive: $navigateToSummary,
                    label: { EmptyView() }
                )
                .hidden()
            }
            .navigationTitle("JanAI")
            .sheet(isPresented: $showScanner) {
                ScannerView { code in
                    // Accept first scanned code then dismiss.
                    viewModel.janCode = code
                    showScanner = false
                }
            }
            .alert(item: $viewModel.alert) { alertItem in
                Alert(title: Text("エラー"), message: Text(alertItem.message), dismissButton: .default(Text("OK")))
            }
        }
    }
    
    /// Initiates the API call to Dify using the current JAN code.
    private func sendJan() {
        summaryJanCode = viewModel.janCode
        Task {
            viewModel.isSending = true
            do {
                let text = try await environment.difyClient.sendJAN(jan: viewModel.janCode)
                summaryText = text
                navigateToSummary = true
            } catch {
                viewModel.alert = AlertItem(message: error.localizedDescription)
            }
            viewModel.isSending = false
        }
    }
}
