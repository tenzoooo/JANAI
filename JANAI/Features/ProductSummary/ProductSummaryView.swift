//
//  ProductSummaryView.swift
//  JANAI
//
//  Created by てんぞおおおお on 2025/08/10.
//
// Requires: None

import SwiftUI

/// Displays the summary text returned from Dify for a given JAN code and provides
/// a button to continue chatting. The view is navigated to from `HomeView`.
struct ProductSummaryView: View {
    let janCode: String
    let summaryText: String
    @State private var navigateToChat = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ScrollView {
                Text(summaryText)
                    .padding()
            }
            NavigationLink(destination: ChatView(janCode: janCode), isActive: $navigateToChat) {
                EmptyView()
            }.hidden()
            Button("チャットする") {
                navigateToChat = true
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal)
            Spacer()
        }
        .navigationTitle("商品情報")
        .navigationBarTitleDisplayMode(.inline)
    }
}
