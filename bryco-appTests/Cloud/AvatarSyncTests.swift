import BryqoDomain
import Foundation
import Testing
import UIKit
@testable import bryco_app

/// The profile photo follows the account to another phone, and never follows the phone to another
/// account.
@MainActor
@Suite("Avatar sync")
final class AvatarSyncTests {
    private var account: String? = "ana"
    private let cloud = FakeCloudStore(.notFound)
    private let store = AvatarStore(
        fileURL: .temporaryDirectory.appendingPathComponent("avatar-sync-\(UUID().uuidString).jpg")
    )
    private lazy var state = BryqoAppState(
        inMemory: true, cloudStore: cloud, signedInUID: { [unowned self] in account }, avatarStore: store
    )

    private func jpeg(_ color: UIColor = .systemGreen) -> Data {
        UIGraphicsImageRenderer(size: CGSize(width: 40, height: 40)).jpegData(withCompressionQuality: 0.9) {
            color.setFill()
            $0.fill(CGRect(x: 0, y: 0, width: 40, height: 40))
        }
    }

    private func sync(photo: Data?) async {
        cloud.loadResult = .found(CloudBackup(), photo: photo)
        await state.syncWithCloud()
        await state.avatarUpload?.value
    }

    private func pick(_ photo: Data) async throws {
        try await state.setAvatar(photo)
        await state.avatarUpload?.value
    }

    @Test("A picked photo goes to the account, exactly as it is on the device")
    func upload() async throws {
        await sync(photo: nil)
        try await pick(jpeg())

        #expect(cloud.photos.count == 1)
        #expect(await cloud.photos.last == store.load())
    }

    @Test("A new phone with the same account gets the photo back")
    func newPhone() async {
        let photo = jpeg()
        await sync(photo: photo)

        #expect(state.avatarImage != nil)
        #expect(await store.load() == photo)
        #expect(cloud.photos.isEmpty, "Nothing to send back")
    }

    @Test("Picked offline or refused, the photo stays and is sent on the next sync")
    func retry() async throws {
        cloud.acceptsPhotos = false
        await sync(photo: nil)
        try await pick(jpeg())
        #expect(state.avatarImage != nil)
        #expect(!state.isAvatarInAccount)

        cloud.acceptsPhotos = true
        await sync(photo: jpeg(.red))  // the older one, still in the backup
        #expect(await cloud.photos.last == store.load())
        #expect(cloud.photos.count == 2)
        #expect(state.isAvatarInAccount)

        await sync(photo: cloud.photos.last ?? nil)
        #expect(cloud.photos.count == 2, "Sent once it is accepted, and never again")
    }

    @Test("A photo from before the backup kept them is sent")
    func olderPhoto() async throws {
        _ = try await store.save(jpeg())
        await sync(photo: nil)

        #expect(await cloud.photos == [store.load()])
        #expect(await store.load() != nil)
    }

    @Test("Going back to the Brix removes the photo from the account")
    func remove() async throws {
        await sync(photo: jpeg())
        await state.removeAvatar()
        await state.avatarUpload?.value

        #expect(cloud.photos == [nil])
        #expect(state.avatarImage == nil)
    }

    @Test("Changed or removed on another phone, it changes here too")
    func otherPhone() async {
        await sync(photo: jpeg())
        let newer = jpeg(.blue)
        await sync(photo: newer)
        #expect(await store.load() == newer)

        await sync(photo: nil)
        #expect(state.avatarImage == nil)
        #expect(await store.load() == nil)
        #expect(cloud.photos.isEmpty)
    }

    @Test("A photo picked during the download isn't replaced by the older one")
    func pickedDuringDownload() async throws {
        await sync(photo: jpeg())
        var picking: Task<Void, any Error>?
        cloud.onLoad = { [unowned self] in
            let photo = jpeg(.blue)
            picking = Task { try await self.state.setAvatar(photo) }
        }
        await sync(photo: jpeg())
        try await picking?.value
        await state.avatarUpload?.value

        #expect(await cloud.photos.last == store.load())
    }

    @Test("Another account never sees or receives the photo of the previous one", arguments: [false, true])
    func anotherAccount(wasUploaded: Bool) async throws {
        cloud.acceptsPhotos = wasUploaded
        await sync(photo: nil)
        try await pick(jpeg())
        let sent = cloud.photos.count

        account = "bia"
        cloud.acceptsPhotos = true
        await sync(photo: nil)

        #expect(state.avatarImage == nil)
        #expect(await store.load() == nil)
        #expect(cloud.photos.count == sent)
    }

    @Test("A broken photo in the backup doesn't take away the good one")
    func brokenPhoto() async throws {
        let photo = jpeg()
        await sync(photo: photo)
        await sync(photo: Data("not an image".utf8))

        #expect(await store.load() == photo)
        #expect(state.avatarImage != nil)
    }
}
