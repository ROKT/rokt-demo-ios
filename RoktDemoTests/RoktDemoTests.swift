//
//  RoktDemoTests.swift
//  RoktDemoTests
//
//  Copyright 2020 Rokt Pte Ltd
//
//  Licensed under the Rokt Software Development Kit (SDK) Terms of Use
//  Version 2.0 (the "License");
//
//  You may not use this file except in compliance with the License.
//
//  You may obtain a copy of the License at https://rokt.com/sdk-license-2-0/

import XCTest
@testable import RoktDemo

class RoktDemoTests: XCTestCase {

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    func testQRCodeProductsBecomeEachSlotsCatalogItems() throws {
        let json = """
        {"tagId":"tag","previewId":"preview","versionId":"version","creativeIds":["c1","c2"],
        "language":"en","layoutVariantIds":["variant"],
        "catalogItems":[[{"item_id":"v1","group_id":"p1","copy":{"sourceSupplierId":"shop"}}],[]]}
        """
        let viewModel = LayoutDemoViewModel()
        viewModel.preview = try JSONDecoder().decode(PreviewData.self, from: Data(json.utf8))

        let slots = try demoSlots(viewModel.getAttributes())

        let first = try XCTUnwrap(slots[0]["catalog_items"] as? [[String: Any]])
        XCTAssertEqual(first.first?["item_id"] as? String, "v1")
        XCTAssertEqual(first.first?["group_id"] as? String, "p1")
        XCTAssertEqual((first.first?["copy"] as? [String: String])?["sourceSupplierId"], "shop")
        XCTAssertNil(slots[1]["catalog_items"])
    }

    func testOlderQRCodeWithoutProductsStillDecodesAndSendsNone() throws {
        let json = """
        {"tagId":"tag","previewId":"preview","versionId":"version","creativeIds":["c1"],
        "language":"en","layoutVariantIds":["variant"]}
        """
        let viewModel = LayoutDemoViewModel()
        viewModel.preview = try JSONDecoder().decode(PreviewData.self, from: Data(json.utf8))

        let slots = try demoSlots(viewModel.getAttributes())

        XCTAssertNil(slots[0]["catalog_items"])
    }

    func testMalformedProductsNeverFailTheScan() throws {
        let json = """
        {"tagId":"tag","previewId":"preview","versionId":"version","creativeIds":["c1","c2","c3"],
        "language":"en","layoutVariantIds":["variant"],
        "catalogItems":[[null,{"item_id":" ","group_id":"p0"},{"item_id":{"x":1},"group_id":"p1"},
        {"item_id":"v2","group_id":"p2","copy":{"sourceSupplierId":{"x":1}}}],null,"oops"]}
        """
        let viewModel = LayoutDemoViewModel()
        viewModel.preview = try JSONDecoder().decode(PreviewData.self, from: Data(json.utf8))

        let slots = try demoSlots(viewModel.getAttributes())

        let first = try XCTUnwrap(slots[0]["catalog_items"] as? [[String: Any]])
        XCTAssertEqual(first.count, 1)
        XCTAssertEqual(first.first?["item_id"] as? String, "v2")
        XCTAssertNil(slots[1]["catalog_items"])
        XCTAssertNil(slots[2]["catalog_items"])
    }

    func testCopyKeepsItsStringValuesWhenOneIsNot() throws {
        let json = """
        {"tagId":"tag","previewId":"preview","versionId":"version","creativeIds":["c1"],
        "language":"en","layoutVariantIds":["variant"],
        "catalogItems":[[{"item_id":"v1","group_id":"p1",
        "copy":{"sourceSupplierId":"shop","extra":{"x":1},"count":3}}]]}
        """
        let viewModel = LayoutDemoViewModel()
        viewModel.preview = try JSONDecoder().decode(PreviewData.self, from: Data(json.utf8))

        let slots = try demoSlots(viewModel.getAttributes())

        let first = try XCTUnwrap(slots[0]["catalog_items"] as? [[String: Any]])
        let copy = try XCTUnwrap(first.first?["copy"] as? [String: String])
        XCTAssertEqual(copy, ["sourceSupplierId": "shop"])
    }

    private func demoSlots(_ attributes: [String: String]) throws -> [[String: Any]] {
        let config = try XCTUnwrap(attributes["demo_config"])
        let root = try XCTUnwrap(
            JSONSerialization.jsonObject(with: Data(config.utf8)) as? [String: Any]
        )
        let layouts = try XCTUnwrap(root["layouts"] as? [[String: Any]])
        return try XCTUnwrap(layouts.first?["slots"] as? [[String: Any]])
    }

    func testExample() throws {
        // This is an example of a functional test case.
        // Use XCTAssert and related functions to verify your tests produce the correct results.
    }

    func testPerformanceExample() throws {
        // This is an example of a performance test case.
        self.measure {
            // Put the code you want to measure the time of here.
        }
    }

}
