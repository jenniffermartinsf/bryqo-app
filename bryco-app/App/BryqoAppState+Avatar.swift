import BryqoDomain
import Foundation
import UIKit

/// The profile photo: a file on the device and a copy in the account's backup, so that it comes
/// back on another phone.
extension BryqoAppState {
    static let avatarSyncKey = "bryqo.avatar.syncedAccountId"
    private static let changedHere = ""

    /// The account whose backup has this same photo (or the same lack of one).
    /// Empty when the person changed it here and the backup doesn't know yet; `nil` before the first sync.
    private var avatarSync: String? {
        get { defaults.string(forKey: Self.avatarSyncKey) }
        set { defaults.set(newValue, forKey: Self.avatarSyncKey) }
    }

    var isAvatarInAccount: Bool { avatarImage != nil && avatarSync != nil && avatarSync == signedInUID() }

    func loadAvatar() async {
        guard avatarImage == nil else { return }
        let revision = avatarRevision
        guard let data = await avatarStore.load() else { return }
        let image = await UIImage(data: data)?.byPreparingForDisplay()
        guard revision == avatarRevision else { return }
        avatarImage = image
    }

    /// Shrinks and stores a picked photo. The work happens off the main actor; only the
    /// final assignment runs here. Throws `CancellationError` if a newer photo replaced it.
    func setAvatar(_ photo: Data) async throws {
        avatarRevision += 1  // a download under way must not bring the old one back
        let avatar = try await avatarStore.save(photo)
        avatarRevision += 1
        let revision = avatarRevision
        avatarSync = Self.changedHere
        startAvatarUpload()

        let image = await UIImage(data: avatar)?.byPreparingForDisplay()
        guard revision == avatarRevision else { throw CancellationError() }
        avatarImage = image
    }

    /// Back to the Brix, here and in the backup.
    func removeAvatar() async {
        await eraseAvatar()
        avatarSync = Self.changedHere
        startAvatarUpload()
    }

    /// Takes the photo off this device only.
    func eraseAvatar() async {
        avatarRevision += 1
        avatarImage = nil
        defaults.removeObject(forKey: Self.avatarSyncKey)
        await avatarStore.remove()
    }

    /// Joins the photo on the device with the one in the backup. What the person changed here wins;
    /// otherwise the backup does, also when the photo was removed on another phone.
    /// - Parameter revision: `avatarRevision` from before the download.
    func reconcileAvatar(with cloud: Data?, uid: String, since revision: Int) async {
        if avatarSync == Self.changedHere { return startAvatarUpload() }
        let local = await avatarStore.load()
        guard revision == avatarRevision, signedInUID() == uid else { return }

        guard let cloud else {
            if local == nil {
                avatarSync = uid
            } else if avatarSync == uid {
                await eraseAvatar()
                avatarSync = uid
            } else {
                // A photo from before the backup kept them.
                startAvatarUpload()
            }
            return
        }
        if cloud != local {
            guard let image = await UIImage(data: cloud)?.byPreparingForDisplay(),
                  await avatarStore.adopt(cloud, replacing: local),
                  revision == avatarRevision
            else { return }
            avatarImage = image
        }
        avatarSync = uid
    }

    /// Doesn't hold the screen: offline, the next sync tries again.
    private func startAvatarUpload() {
        avatarUpload = Task { await uploadAvatar() }
    }

    private func uploadAvatar() async {
        guard let uid = cloudUIDForWrites else { return }
        let revision = avatarRevision
        let avatar = await avatarStore.load()
        guard revision == avatarRevision, cloudUIDForWrites == uid,
              await cloudStore.savePhoto(avatar, uid: uid),
              revision == avatarRevision, cloudUIDForWrites == uid
        else { return }
        avatarSync = uid
    }
}
