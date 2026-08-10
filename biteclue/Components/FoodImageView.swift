//
//  FoodImageView.swift
//  biteclue
//
//  Shows a food's real product photo when one is available (Open Food
//  Facts provides these for most packaged products), falling back to a
//  keyword-guessed emoji for manual entries or products with no photo.
//

import SwiftUI

struct FoodImageView: View {
    let url: URL?
    let foodName: String
    var size: CGFloat = 44
    var cornerRadius: CGFloat = 10

    var body: some View {
        Group {
            if let url {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    case .failure:
                        emojiFallback
                    case .empty:
                        ProgressView()
                    @unknown default:
                        emojiFallback
                    }
                }
            } else {
                emojiFallback
            }
        }
        .frame(width: size, height: size)
        .background(Color(uiColor: .tertiarySystemFill))
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .accessibilityHidden(true)
    }

    private var emojiFallback: some View {
        Text(FoodEmoji.emoji(for: foodName))
            .font(.system(size: size * 0.5))
    }
}

#Preview {
    HStack {
        FoodImageView(url: nil, foodName: "Greek Yogurt")
        FoodImageView(url: URL(string: "https://images.openfoodfacts.org/images/products/000/000/000/0001/front_thumb.jpg"), foodName: "Greek Yogurt")
    }
    .padding()
}
