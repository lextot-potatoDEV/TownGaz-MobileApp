const List<String> kAdminEmails = [
  'admin@towngaz.com',
];

bool isAdminEmail(String email) {
  return kAdminEmails.contains(email.trim().toLowerCase());
}
