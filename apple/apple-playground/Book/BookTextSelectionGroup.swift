import SwiftUI
import SwiftUI_SPI

/// Experiments with grouping selection across separate text views.
@available(iOS 27.2, *)
struct BookTextSelectionGroup: View {

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 24) {
        Text("TextSelectionGroup")
          .font(.title2.bold())

        Text("TextSelectionGroupModifier combines selection across multiple Text views. Drag the selection handles from this paragraph into the heading or the columns below.")

        Label("example.com", systemImage: "safari")
          .font(.caption)
          .padding(8)
          .background(.quaternary, in: Capsule())
          .textSelection(.disabled)

        HStack(alignment: .top, spacing: 16) {
          column("ABC")
          Divider()
          column("DEF")
        }
        .fixedSize(horizontal: false, vertical: true)

        Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 12) {
          ForEach(["ABC", "DEF", "GHI"], id: \.self) { title in
            GridRow {
              Text(title)
              Text("The quick brown fox jumps over the lazy dog.")
            }
            Divider()
          }
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      ._textSelectionGroup_v2()
      .textSelection(.enabled)
      .padding()
    }
  }

  private func column(_ title: String) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(title)
        .font(.headline)
        .frame(maxWidth: .infinity)
      Text("Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore.")
        .lineLimit(3)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

}

#Preview("Text Selection Group") {
  if #available(iOS 27.2, *) {
    BookTextSelectionGroup()
  } else {
    Text("Requires iOS 27.2")
  }
}
