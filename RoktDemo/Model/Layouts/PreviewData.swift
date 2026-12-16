//
//  PreviewData.swift
//  RoktDemo
//
//  Copyright 2020 Rokt Pte Ltd
//
//  Licensed under the Rokt Software Development Kit (SDK) Terms of Use
//  Version 2.0 (the "License");
//
//  You may not use this file except in compliance with the License.
//
//  You may obtain a copy of the License at https://rokt.com/sdk-license-2-0/

import Foundation

struct PreviewData: Codable {
    let tagId: String
    let previewId: String
    let versionId: String
    let creativeIds: [String]
    let layoutVariantIds: [String]
    let language: String
    let catalogItemId: String?
    /// The products of each slot, in `creativeIds` order (empty for a slot with none). Absent
    /// from a QR code with no products, and from older ones.
    let catalogItems: [[PreviewCatalogItem]]?
}

extension PreviewData {
    enum CodingKeys: String, CodingKey {
        case tagId, previewId, versionId, creativeIds, layoutVariantIds, language, catalogItemId
        case catalogItems
    }

    /// `catalogItems` is read leniently: a slot or item of the wrong shape becomes no products,
    /// so one malformed entry never fails the scan, as before the key existed.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        tagId = try container.decode(String.self, forKey: .tagId)
        previewId = try container.decode(String.self, forKey: .previewId)
        versionId = try container.decode(String.self, forKey: .versionId)
        creativeIds = try container.decode([String].self, forKey: .creativeIds)
        layoutVariantIds = try container.decode([String].self, forKey: .layoutVariantIds)
        language = try container.decode(String.self, forKey: .language)
        catalogItemId = try container.decodeIfPresent(String.self, forKey: .catalogItemId)
        catalogItems = (try? container.decodeIfPresent([LenientCatalogSlot].self, forKey: .catalogItems))?
            .map(\.items)
    }
}

/// A real catalog product for a slot, as the QR code names it: the variant (`item_id`), its
/// product (`group_id`) and the catalog source (`copy.sourceSupplierId`). The API looks the
/// product up by these, so the preview shows its own title, price and images. Each field is read
/// leniently: one of the wrong type is nil.
struct PreviewCatalogItem: Codable, Equatable {
    let itemId: String?
    let groupId: String?
    let copy: [String: String]?

    enum CodingKeys: String, CodingKey {
        case itemId = "item_id"
        case groupId = "group_id"
        case copy
    }

    init(itemId: String?, groupId: String?, copy: [String: String]?) {
        self.itemId = itemId
        self.groupId = groupId
        self.copy = copy
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        itemId = (try? container.decodeIfPresent(String.self, forKey: .itemId)) ?? nil
        groupId = (try? container.decodeIfPresent(String.self, forKey: .groupId)) ?? nil
        let rawCopy = (try? container.decodeIfPresent([String: StringOrSkipped].self, forKey: .copy)) ?? nil
        let strings = rawCopy?.compactMapValues { $0.value }
        copy = strings?.isEmpty == false ? strings : nil
    }
}

/// A `copy` value: kept when it is a string, otherwise skipped without failing the rest.
private struct StringOrSkipped: Decodable {
    let value: String?

    init(from decoder: Decoder) throws {
        value = try? decoder.singleValueContainer().decode(String.self)
    }
}

/// One slot's products, skipping any entry that is not a product; a slot that is not a list
/// holds none.
private struct LenientCatalogSlot: Decodable {
    let items: [PreviewCatalogItem]

    private struct Skipped: Decodable {
        init(from decoder: Decoder) throws {}
    }

    init(from decoder: Decoder) throws {
        guard var list = try? decoder.unkeyedContainer() else {
            items = []
            return
        }
        var found: [PreviewCatalogItem] = []
        while !list.isAtEnd {
            if let item = try? list.decode(PreviewCatalogItem.self) {
                found.append(item)
            } else if (try? list.decode(Skipped.self)) == nil {
                break
            }
        }
        items = found
    }
}
