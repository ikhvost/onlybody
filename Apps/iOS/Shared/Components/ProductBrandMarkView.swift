import SwiftUI

struct ProductBrandMarkView: View {
    let brand: ProductBrand
    let size: CGFloat

    var body: some View {
        switch brand {
        case .onlyBody:
            OBMarkView(size: size)
        case .onlyWeights:
            OWMarkView(size: size)
        }
    }
}
