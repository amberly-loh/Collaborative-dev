<!-- 
COLLABORATIVE PLANNING - VISUAL ARCHITECTURE SUMMARY
=====================================================

This file provides a visual reference for the complete implementation
-->

# 🏗️ Collaborative Planning - Complete Architecture

## Architecture Layers (MVVM)

```
┌─────────────────────────────────────────────────────────────────┐
│ 🎨 USER INTERACTION                                             │
│ (User clicks button, types text, navigates)                     │
└────────────┬──────────────────────────────────────────────────┬─┘
             │                                                  │
             ▼                                                  ▼
┌──────────────────────────┐                    ┌──────────────────────┐
│ 📱 VIEW LAYER            │                    │ 📱 VIEW LAYER        │
│ collab_plan_main_view    │                    │ route_display_view   │
│ plan_workspace_tab       │────────────┬───────▶ (displays route)     │
│ day_tabs_builder         │            │       └──────────────────────┘
│ activity_cards_builder   │            │
│ (ONLY calls ViewModel)   │            │
└────────────┬─────────────┘            │
             │                          │
             ▼                          ▼
┌────────────────────────────────────────────────┐
│ 🧠 VIEWMODEL LAYER                             │
│ collaborative_planning_view_model              │
│                                                │
│ State:                                         │
│  • _currentPlan, _userPlans, _isLoading       │
│  • _currentGroup, _groupMembers                │
│  • _errorMessage, _locationSearchResults      │
│                                                │
│ Methods (only call Repository):               │
│  • createNewPlan(), addDayTab()               │
│  • calculateDayRoute() ← A10.3                │
│  • createTripGroup(), joinGroupWithCode()     │
│                                                │
│ Responsibility:                                │
│  ✓ State management                           │
│  ✓ Async operation coordination               │
│  ✓ Error state tracking                       │
│  ✗ NO business logic                          │
│  ✗ NO UI rendering                            │
└────────────┬─────────────────────────────────┘
             │
             ▼ (ONLY calls Repository)
┌────────────────────────────────────────────────┐
│ 📊 REPOSITORY LAYER                            │
│ collaborative_planning_repository              │
│                                                │
│ UC401 Operations:                              │
│  • createTravelPlan(), fetchUserPlans()       │
│  • addDayTab(), addActivity()                 │
│  • calculateDayRoute() ← calls OSRMService    │
│  • searchLocations() ← calls OSMService       │
│                                                │
│ UC402 Operations:                              │
│  • createTripGroup(), joinGroupWithCode()     │
│  • addGroupMember(), removeGroupMember()      │
│  • leaveGroup()                               │
│                                                │
│ Responsibility:                                │
│  ✓ Coordinate services                        │
│  ✓ Implement business workflows               │
│  ✗ NO direct UI access                        │
│  ✗ NO ViewModel calls                         │
└────────────┬─────────────────────────────────┘
             │
        ┌────┼────┬─────────────┐
        ▼    ▼    ▼             ▼
   ┌────────────────┐   ┌───────────────┐
   │ 🔧 SERVICES    │   │ 🔧 SERVICES   │
   │ Supabase       │   │ OSM Geocoding │
   │ (Database)     │   │ (Location)    │
   └────────────────┘   └───────────────┘
        ▼
   ┌────────────────┐
   │ 🔧 SERVICES    │
   │ OSRM Routing   │ ← A10.3: Route calculation
   │ (Routes)       │
   └────────────────┘
        ▼
   ┌────────────────┐
   │ 🔧 SERVICES    │
   │ Google         │
   │ Translate      │ ← Localization
   │ (Languages)    │
   └────────────────┘
        │
        ▼
   ┌────────────────┐
   │ 🌐 EXTERNAL    │
   │ APIS           │
   └────────────────┘
```

---

## 🛣️ Routing Workflow (A10)

```
┌──────────────────────────────────────────────────────────────────────┐
│ A10: Select View Route Map [FR401_6]                                 │
└──────────────────────────────────────────────────────────────────────┘

A10.1: Traveller click "View Day X Route"
       └─> day_tabs_builder.dart::_viewDayRoute()
           └─> Shows loading dialog

A10.2: System retrieve coordinate stored in card structure [C9]
       └─> ActivityItem.latitude, ActivityItem.longitude
           (from PlanDay.activities[])

A10.3: System send coordinate and request to OSRM routing [C2] [FR401_6]
       └─> viewModel.calculateDayRoute()
           └─> repository.calculateDayRoute(activities)
               └─> osrmService.calculateRoute(waypoints)
                   └─> HTTP POST: https://router.project-osrm.org/route/v1/car/...
                       Returns: RouteData {
                         distance: 15234.5 (meters),
                         duration: 1847.2 (seconds),
                         polyline: "encoded_string",
                         waypoints: [RouteWaypoint]
                       }

A10.4: System display notification banner [M26]
       └─> notify(
             CollabMessages.redirectingToMapRoute(dayIndex + 1),
             Colors.blue
           )
           Display: "Redirecting to map to show Day 1 route..."

A10.5: Use case end
       └─> Show RouteDisplayView dialog
           ├─ Distance formatted (e.g., "15.2 km")
           ├─ Duration formatted (e.g., "30 min")
           ├─ Stop count (e.g., "4 stops")
           ├─ Waypoint list with sequence numbers
           └─ "View on Map" button
               └─> Navigate to map_module_view
                   └─> Display polyline + markers
```

---

## 🌍 Localization System

```
┌─────────────────────────────────────────────────┐
│ LocalizationProvider (Singleton)                 │
├─────────────────────────────────────────────────┤
│ • currentLanguage: TranslationLanguage          │
│ • supportedLanguages: [12 languages]            │
│                                                  │
│ Methods:                                         │
│ • setLanguage(language) → notify listeners      │
│ • translate(text) → String (cached)             │
│ • translateBatch(texts) → Map<String,String>    │
│ • translatePlace(name, desc) → Map              │
└─────────────────────────────────────────────────┘
           ▲
           │ uses
           │
    ┌──────┴──────────────────────────┐
    ▼                                  ▼
┌────────────────────┐      ┌──────────────────────┐
│ CollabMessages     │      │ GoogleTranslateService
│ (System Messages)  │      │ (Content Translation)
├────────────────────┤      ├──────────────────────┤
│ No Translation:    │      │ Translates:          │
│ • planCreated...   │      │ • Place names        │
│ • dateTabAdded...  │      │ • Activity titles    │
│ • cardRemoved...   │      │ • Descriptions      │
│ • redirecting...   │      │ • User content      │
│ • etc.             │      │ (to current lang)    │
└────────────────────┘      └──────────────────────┘

Language Selection Flow:
┌─────────────────────────────┐
│ User clicks "Language"      │ (Settings/Profile)
└────────────┬────────────────┘
             │
             ▼
┌─────────────────────────────┐
│ LanguageSettingsDialog      │ (Shows language list)
└────────────┬────────────────┘
             │
             ▼ (User selects language)
┌─────────────────────────────┐
│ LocalizationProvider        │
│ .setLanguage(spanish)       │ (Notifies listeners)
└────────────┬────────────────┘
             │
             ▼ (Updates UI)
┌─────────────────────────────┐
│ All Views Rebuild           │
│ (LocalizationBuilder)       │ (Show translated content)
└─────────────────────────────┘
```

---

## 📁 File Organization

```
lib/
│
├── core/
│   ├── constants/
│   │   └── collab_messages.dart .......................... System messages
│   │
│   └── localization/
│       ├── localization_provider.dart .................... Global language mgmt
│       ├── language_settings_dialog.dart ................. UI for settings
│       └── LOCALIZATION_USAGE_GUIDE.md ................... Examples
│
├── data_layer/
│   ├── Models/
│   │   ├── collaborative_models.dart ..................... Domain models
│   │   └── collab_plan/
│   │       └── index.dart ............................... Barrel export
│   │
│   ├── Repositories/
│   │   └── collaborative_planning_repository.dart ........ Orchestration
│   │
│   └── Service Managers/Remote Services/
│       ├── supabase_service.dart ......................... Database
│       ├── osm_title_service.dart ........................ Geocoding
│       ├── osrm_routing_service.dart ..................... Routing (A10)
│       └── google_translate_service.dart ................. Localization
│
└── ui_layer/
    ├── ViewModel/
    │   └── collaborative_planning_view_model.dart ........ State + Coordination
    │
    └── View/collab_plan/
        ├── collab_plan_main_view.dart .................... Entry point
        ├── MVVM_ARCHITECTURE_GUIDE.md .................... Enforcement
        │
        ├── tabs/
        │   ├── plan_workspace_tab.dart ................... UC401 workspace
        │   ├── plan_history_tab.dart ..................... Past plans
        │   ├── plan_groups_tab.dart ...................... UC402 groups
        │   │
        │   └── components/
        │       ├── day_tabs_builder.dart ................. A10 routing here
        │       ├── activity_cards_builder.dart ........... Activity UI
        │       └── empty_workspace_placeholder.dart ....... Empty state
        │
        └── dialogs/
            └── route_display_view.dart ................... A10 visualization

MAP Integration:
└── ui_layer/View/map_module/
    └── MAP_ROUTING_INTEGRATION.md ........................ Map integration guide
```

---

## ✅ Enforcement Checklist

### View Layer (lib/ui_layer/View/collab_plan/)
- ✓ Imports ViewModel only (NO Repository, NO Services)
- ✓ All user messages from CollabMessages
- ✓ All async operations via ViewModel methods
- ✓ All error handling via ViewModel.errorMessage
- ✓ All state from ViewModel (observable)

### ViewModel Layer (lib/ui_layer/ViewModel/)
- ✓ Imports Repository only (NO Services)
- ✓ No UI framework imports (except ChangeNotifier)
- ✓ Stores errors in state, doesn't throw
- ✓ Calls notifyListeners() after state changes
- ✓ Methods are async, return bool/data

### Repository Layer (lib/data_layer/Repositories/)
- ✓ Imports Services only
- ✓ No ViewModel or UI imports
- ✓ Coordinates between services
- ✓ Implements business logic (UC401, UC402)
- ✓ Error handling from services

### Service Layer (lib/data_layer/Service Managers/)
- ✓ No ViewModel or Repository imports
- ✓ Single external system per service
- ✓ Leaf nodes in dependency graph
- ✓ Static initialization methods
- ✓ Return domain models or null

---

## 🎯 Key Features Implemented

✅ **Strict MVVM Architecture**
  • One-way dependency flow
  • View → ViewModel → Repository → Services
  • No circular dependencies
  • Testable at each layer

✅ **Routing Workflow (A10)**
  • User clicks "View Day X Route"
  • OSRM calculates route from coordinates
  • Route displayed in dialog/bottom sheet
  • Integration with map module

✅ **Global Localization**
  • 12 supported languages
  • Google Translate integration
  • Caching for performance
  • Language switching in settings

✅ **Message Compliance**
  • All UI strings from CollabMessages
  • No tracking IDs in messages
  • Verbatim system messages
  • User content translated on demand

✅ **Component-Based UI**
  • Modular view structure
  • Reusable components
  • Clear separation of concerns
  • Easy to test and maintain

---

## 📚 Documentation Provided

1. **MVVM_ARCHITECTURE_GUIDE.md**
   - Complete enforcement rules
   - Layer responsibilities
   - Examples and patterns
   - Testing strategies

2. **LOCALIZATION_USAGE_GUIDE.md**
   - How to use translations
   - Examples for different scenarios
   - Batch translation patterns
   - Performance optimization

3. **MAP_ROUTING_INTEGRATION.md**
   - How to integrate with map module
   - Polyline rendering example
   - Marker placement
   - Navigation setup

4. **IMPLEMENTATION_SUMMARY.md**
   - Complete overview
   - All files created
   - Architecture highlights
   - Next steps

---

## 🚀 Ready for Development

All architectural foundations are in place:
- ✅ Models defined
- ✅ Services implemented
- ✅ Repository orchestration complete
- ✅ ViewModel state management ready
- ✅ Views following MVVM pattern
- ✅ Routing workflow implemented
- ✅ Localization integrated
- ✅ Message compliance enforced

**Next: Wire up to app shell and start testing!**
