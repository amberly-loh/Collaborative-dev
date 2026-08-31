/// Verbatim system message constants for Collaborative Planning Module (UC401 & UC402)
/// No metadata labels/identifiers should appear in UI, dialogs, or logic
class CollabMessages {
  // UC401 - Manage Travel Plan Messages
  static const String noSavedPlans =
      "You don't have any saved travel plans yet. Create your first plan to start arranging itinerary cards. ";

  static String daysTabsCreated(int days) =>
      "$days days$days Day tabs will be created ";

  static const String planCreatedSuccess =
      "New travel plan created successfully! ";

  static String deletePlanConfirmation(String title) =>
      'Are you sure you want to delete "$title"? All associated itinerary cards, date tabs, and group data will be permanently removed. ';

  static const String planDeletedSuccess =
      "Travel plan and associated data deleted";

  static const String planAddedToList = "New plan added to your list";

  static const String invalidCode = "Invalid code, please try again";

  static const String dateTabAddedSuccess =
      "New date tab added chronologically! ";

  static const String dateTabUpdatedSuccess = "Date tab updated.";

  static String deleteDateTabConfirmation(dynamic day) =>
      "Delete Day $day? Associated itinerary cards will be removed.";

  static const String dateTabRemovedSuccess = "Date tab removed.";

  static const String cardAddedSuccess = "Trip card added successfully";

  static const String fieldRequired = "Please fill out this field.";

  static const String noMatchFound =
      "No matc found. Please enter again.";

  static String timeConflictDetected(dynamic count) =>
      "$count Time Conflict Detected";

  static const String clickToResolveOverlap =
      "click to resolve schedule overlap";

  static const String scheduleAutoAdjusted =
      "Schedule time automatically recalculated and adjusted";

  static const String routeUnavailable = "Route data unavailable.";

  static String addedLocation(String name) => 'Added "$name"';

  static const String confirmExportPdf =
      "Are you sure you want to export this trip plan into PDF? ";

  static const String generatingPdf = "Generating PDF";

  static const String exportPdfSuccess =
      "Trip plan exported successfully into PDF and downloaded!";

  static const String exportNeedOneCard =
      "Error: Need at least 1 card to export trip plan.";

  static const String exportErrorRetry =
      "Exportation error: Please try again ";

  static String deleteCardConfirmation(String title) =>
      "Are you sure to delete card $title?";

  static const String cardRemovedSuccess = "Itinerary card removed.";

  static String redirectingToMapRoute(dynamic day) =>
      "Reedirecting to map to show Day $day route in time order.";

  // UC402 - Manage Trip Group Messages
  static const String tripInviteShared = "Trip invitation shared!";

  static const String confirmLeaveGroup =
      "Are your sure you would like to leave? ";

  static const String adminTransferWarning =
      "Warning: You must transfer admin rights before leaving the group. Are you sure, you would like to proceed?";

  static const String memberListUpdated =
      "Member list updated successfully.";

  static const String confirmRemoveMember =
      "Are your sure you want to remove member selected? ";
}
