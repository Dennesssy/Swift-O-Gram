// !ai review
//
//  PersistenceService.swift
//  Swift-O-Gram (InstaMacPro-style scaffold)
//

import Foundation

protocol PersistenceService {
    func save(data: Data, to url: URL) throws
    func load(from url: URL) throws -> Data
}

struct DefaultPersistenceService: PersistenceService {
    func save(data: Data, to url: URL) throws {
        try data.write(to: url, options: .atomic)
    }
    func load(from url: URL) throws -> Data {
        try Data(contentsOf: url)
    }
}
