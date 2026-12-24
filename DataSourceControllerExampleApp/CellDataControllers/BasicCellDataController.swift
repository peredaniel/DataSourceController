//  Copyright © 2019 Pedro Daniel Prieto Martínez. Distributed under MIT License.

import DataSourceController
import Foundation

struct BasicCellDataController: CellDataController {
    let reuseIdentifier = "basicCell"
    let titleText: String
    let image: UIImage?

    static func populate(with model: Any) -> CellDataController {
        switch model {
        case let text as String:
            BasicCellDataController(titleText: text, image: nil)
        case let product as Product:
            BasicCellDataController(titleText: product.name, image: UIImage(named: product.imageName))
        default:
            BasicCellDataController(titleText: "Incorrect data type", image: nil)
        }
    }
}
