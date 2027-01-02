import BryqoDomain
import Foundation
import SwiftData

/// What the person can do with everything the app keeps about them: take a copy, or delete it.
extension BryqoAppState {
    // MARK: - A copy of the data

    /// Throws when the account's records can't be read.
    func personalData(login: LoginData?) async throws -> PersonalData {
        var lessons: [LessonRecord] = []
        if let uid = signedInUID() { lessons = try await cloudStore.loadLessonRecords(uid: uid) }
        await loadAvatar()
        return PersonalData(
            sobre: .init(gerado_em: now()),
            conta: login.map {
                .init(
                    codigo: $0.uid, email: $0.email, nome: $0.name, endereco_da_foto_do_google: $0.photoURL,
                    criada_em: $0.createdAt, ultimo_acesso_em: $0.lastSignInAt
                )
            },
            suas_escolhas: .init(
                nome: profile?.displayName, experiencia: profile?.experience, objetivo: profile?.goal,
                meta_diaria_em_minutos: profile?.dailyGoalMinutes, o_que_mais_travou: learningObstacle?.rawValue,
                lembrete_diario: notificationsEnabled, tem_foto_neste_aparelho: avatarImage != nil,
                foto_guardada_na_conta: isAvatarInAccount,
                comecou_em: profile?.accountCreatedDate
            ),
            progresso: progressCopy,
            registro_das_licoes: lessons.sorted { $0.lessonId < $1.lessonId }.map {
                .init(licao: $0.lessonId, concluida_em: $0.completedAt, erros: $0.mistakes)
            },
            revisoes: fetchReviews(.init(sortBy: [SortDescriptor(\.nextReviewAt)])).map(\.reviewState).map {
                .init(
                    licao: $0.lessonId, repeticoes: $0.repetitions, facilidade: $0.easeFactor,
                    intervalo_em_dias: $0.intervalDays, ultima_em: $0.lastReviewedAt, proxima_em: $0.nextReviewAt
                )
            },
            firmeza_por_fundamento: mastery.mapValues(\.rawValue),
            respostas_dos_treinos: rows(PracticeAnswerRecord.self).sorted { $0.answeredAt < $1.answeredAt }.map {
                .init(
                    pergunta: $0.questionId, licao: $0.lessonId, nivel: $0.level,
                    acertou: $0.isCorrect, em: $0.answeredAt
                )
            },
            treinos_por_dia: Dictionary(rows(TrainingDay.self).map { ($0.day, $0.count) }) { $1 },
            desafios: challengeProgress.values.sorted { $0.challengeId < $1.challengeId }.map {
                .init(
                    desafio: $0.challengeId, tentativas_sem_passar: $0.failures,
                    resolvido_em: $0.solvedAt, viu_a_solucao_em: $0.revealedAt
                )
            },
            assinatura: subscriptionCopy
        )
    }

    private var subscriptionCopy: PersonalData.Subscription? {
        guard case .active(let period, let until, let willRenew) = subscriptionStore.status else { return nil }
        let plan: String? = switch period {
        case .annual: "ANNUAL"
        case .monthly: "MONTHLY"
        case nil: nil
        }
        return .init(plano: plan, valida_ate: until?.iso, renova_sozinha: willRenew)
    }

    private var progressCopy: PersonalData.Progress {
        .init(
            xp: progress.xp, sequencia_em_dias: progress.streakDays,
            protecoes_de_sequencia: progress.streakFreezeCount, coracoes: progress.hearts,
            ultimo_dia_de_estudo: progress.lastActivityDate?.iso,
            minutos_estudados_hoje: progress.dailyMinutesStudied, xp_ganho_hoje: progress.dailyXpEarned,
            licoes_concluidas: progress.completedLessonIds.sorted(), licoes_sem_erros: progress.perfectLessonCount,
            materiais: progress.earnedMaterials, conquistas: progress.earnedAchievementIds.sorted(),
            dias_de_estudo: progress.activityDates.sorted().map(\.iso),
            xp_por_dia: Dictionary(progress.xpByDate.map { ($0.key.iso, $0.value) }) { $1 }
        )
    }

    // MARK: - Deleting the account

    func askToDeleteAccount() {
        accountDeletion = DeleteAccountModel(
            account: profileAccount, isSubscribed: subscriptionStore.status?.isPurchase == true
        ) { [weak self] in try await self?.deleteAccount() }
    }

    /// Backup, login and device, in this order. The person has just confirmed who they are.
    ///
    /// If the backup or the login can't be deleted, everything on the device stays: the next sync
    /// makes the backup again, and the person can retry.
    func deleteAccount() async throws {
        guard !isDeletingAccount else { return }
        guard let uid = signedInUID() else { throw BryqoAuthError.invalidCredential }
        isDeletingAccount = true
        // Nothing writes to the backup again without a new sync.
        reconciledCloudUID = nil
        do {
            try await cloudStore.deleteAll(uid: uid)
            try await profileAccount.deleteLogin()
        } catch {
            isDeletingAccount = false
            Task { await syncWithCloud() }
            throw error
        }
        eraseDevice()
        isDeletingAccount = false
        await eraseAvatar()
    }

    /// Leaves the app as it was when it was installed.
    private func eraseDevice() {
        setNotificationsEnabled(false)
        ownerUID = nil
        selectedTrackId = nil
        learningObstacle = nil
        defaults.removeObject(forKey: EntryModel.lastUsedKey)
        defaults.removeObject(forKey: Self.reminderOfferedKey)

        rows(LessonReview.self).forEach(modelContext.delete)
        rows(ConceptMastery.self).forEach(modelContext.delete)
        rows(ChallengeRecord.self).forEach(modelContext.delete)
        deletePracticeHistory()
        reviewsChanged()
        practiceRevision += 1
        pendingStreakMilestone = nil

        profile = nil
        progress = UserProgress(heartsUpdatedAt: now())
        saveOnDevice()
        ageCheck = .pending
        accountDeletion = nil
    }
}
