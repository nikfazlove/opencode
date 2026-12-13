import Foundation
import SwiftData

@Model
final class Category {
    var name: String
    var colorHex: String
    var iconName: String
    var sortOrder: Int

    init(name: String, colorHex: String, iconName: String, sortOrder: Int) {
        self.name = name
        self.colorHex = colorHex
        self.iconName = iconName
        self.sortOrder = sortOrder
    }
}
