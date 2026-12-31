/// What the entry screens need from the account: Firebase in the app, a fake in tests.
protocol EntryAccount: AnyObject {
    func signIn(with provider: AccountProvider) async throws
    func signIn(email: String, password: String) async throws
    func createAccount(name: String?, email: String, password: String) async throws
    func sendPasswordReset(to email: String) async throws
}
