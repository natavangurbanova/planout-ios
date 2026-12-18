//
//  WeatherAttributionRow.swift
//  Planout
//

import SwiftUI

struct WeatherAttributionRow: View {
    let credit: WeatherCredit
    
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        HStack(spacing: 10) {
            AsyncImage(url: colorScheme == .dark ? credit.markDarkURL : credit.markLightURL) { image in
                image.resizable().scaledToFit()
            } placeholder: {
                Text(verbatim: " Weather")
                    .font(Typo.caption)
                    .foregroundStyle(Theme.Ink.tertiary)
            }
            .frame(height: 12)
            .accessibilityLabel("Apple Weather")
            
            Link("Legal", destination: credit.legalPageURL)
                .font(Typo.caption)
                .foregroundStyle(Theme.Ink.tertiary)
                .underline()
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
        .padding(.bottom, 8)
    }
}
