import 'package:youpeak/core/network/api_problem.dart';

/// What the splash does when the signed-in user's profile didn't load.
enum SplashStart {
  /// The server definitively says this account can't continue here (gone, or
  /// no valid session): sign out and show the login screen.
  signOut,

  /// The account is blocked: say so (signing out would only hide it).
  blocked,

  /// No answer yet or no connection: keep the session and let the user retry.
  /// Signing out here would erase their local data (downloads, preferences)
  /// because of a slow network.
  retry,
}

/// Whether the installed version [current] is older than [latest], the
/// minimum set in the admin panel. Parts are compared as numbers and a missing
/// part counts as 0. A value that isn't a version never forces an update: it
/// used to throw here and leave the app on the splash screen.
bool isUpdateRequired(String current, String latest) {
  List<int>? parse(String version) {
    final match = RegExp(r"^\s*[vV]?(\d+(?:\.\d+)*)").firstMatch(version);
    return match?.group(1)!.split(".").map((part) => int.tryParse(part) ?? 0).toList();
  }

  final have = parse(current);
  final need = parse(latest);
  if (have == null || need == null) return false;

  final length = have.length > need.length ? have.length : need.length;
  for (var i = 0; i < length; i++) {
    final a = i < have.length ? have[i] : 0;
    final b = i < need.length ? need[i] : 0;
    if (a != b) return a < b;
  }
  return false;
}

/// Decides from why the profile call failed. [problem] is null when the call
/// hasn't answered yet (the splash stops waiting after a few seconds).
SplashStart decideSplashStart(ApiProblem? problem) {
  if (problem == null) return SplashStart.retry;
  switch (problem.kind) {
    case ApiProblemKind.notFound:
    case ApiProblemKind.noSession:
    case ApiProblemKind.sessionExpired:
      return SplashStart.signOut;
    case ApiProblemKind.blocked:
      return SplashStart.blocked;
    case ApiProblemKind.forbidden:
    case ApiProblemKind.offline:
    case ApiProblemKind.timeout:
    case ApiProblemKind.server:
    case ApiProblemKind.refused:
    case ApiProblemKind.unreadable:
      return SplashStart.retry;
  }
}
