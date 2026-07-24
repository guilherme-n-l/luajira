# API Surface

Every service is available through a Go-compatible PascalCase property and a
snake_case property. Every method has a Go-compatible name and a snake_case alias.
Go's `context.Context` argument is omitted; opaque context can be supplied through
the low-level request contract.

## Services

| Service | Methods |
| --- | --- |
| `Board` | `GetAllBoards`, `GetBoard`, `CreateBoard`, `DeleteBoard`, `GetAllSprints`, `GetBoardConfiguration` |
| `Component` | `Create`, `Get` |
| `Customer` | `Create` |
| `Field` | `GetList` |
| `Filter` | `GetList`, `GetFavouriteList`, `Get`, `GetMyFilters`, `Search` |
| `Group` | `Get`, `AddUserByGroupName`, `RemoveUserByGroupName`, `Add`, `Remove` |
| `Issue` | `Get`, `DownloadAttachment`, `PostAttachment`, `DeleteAttachment`, `DeleteLink`, `GetWorklogs`, `Create`, `Update`, `UpdateIssue`, `AddComment`, `UpdateComment`, `DeleteComment`, `AddWorklogRecord`, `UpdateWorklogRecord`, `AddLink`, `Search`, `SearchV2JQL`, `SearchPages`, `GetCustomFields`, `GetTransitions`, `DoTransition`, `DoTransitionWithPayload`, `GetCreateMeta`, `GetEditMeta`, `Delete`, `GetWatchers`, `AddWatcher`, `RemoveWatcher`, `UpdateAssignee`, `GetRemoteLinks`, `AddRemoteLink`, `UpdateRemoteLink` |
| `IssueLinkType` | `GetList`, `Get`, `Create`, `Update`, `Delete` |
| `Organization` | `GetAllOrganizations`, `CreateOrganization`, `GetOrganization`, `DeleteOrganization`, `GetPropertiesKeys`, `GetProperty`, `SetProperty`, `DeleteProperty`, `GetUsers`, `AddUsers`, `RemoveUsers` |
| `PermissionScheme` | `GetList`, `Get` |
| `Priority` | `GetList` |
| `Project` | `GetAll`, `Get`, `GetPermissionScheme` |
| `Request` | `Create`, `CreateComment` |
| `Resolution` | `GetList` |
| `Role` | `GetList`, `Get` |
| `ServiceDesk` | `GetOrganizations`, `AddOrganization`, `RemoveOrganization`, `AddCustomers`, `RemoveCustomers`, `ListCustomers` |
| `Sprint` | `MoveIssuesToSprint`, `GetIssuesForSprint`, `GetIssue` |
| `Status` | `GetAllStatuses` |
| `StatusCategory` | `GetList`, `Get` |
| `User` | `Get`, `GetByAccountID`, `Create`, `Delete`, `GetGroups`, `GetCurrentUser`, `GetSelf`, `Find` |
| `Version` | `Get`, `Create`, `Update` |

`SearchV2JQL`, `Component.Get`, cloud group mutations, and
`User.GetCurrentUser` are Cloud-only. `Group.Add`, `Group.Remove`, `User.GetSelf`,
and `Authentication` are On-Premise-only. Calls made against the wrong profile
return an explicit unsupported-profile error.

## On-Premise Authentication

`Authentication` exposes `AcquireSessionCookie`, `SetBasicAuth`, `Authenticated`,
`Logout`, and `GetCurrentUser`. Response cookies are copied into later request
contracts and cleared after logout.

## Helpers

The query helpers `WithQueryOptions`, `WithMaxResults`, `WithStartAt`,
`WithActive`, `WithInactive`, `WithUsername`, `WithAccountId`, and `WithProperty`
mirror the Go names. `User.Find` accepts these functions after its search value.

Create-meta responses are decorated with `GetProjectWithName`,
`GetProjectWithKey`, `GetIssueTypeWithName`, `GetMandatoryFields`,
`GetAllFields`, and `CheckCompleteAndAvailable`. `InitIssueWithMetaAndFields`
creates a plain issue payload from those definitions.

## Deliberate Corrections

The Lua port keeps the method surface but does not reproduce known malformed
requests in the Go source:

- Issue deletion sends the intended structured `deleteSubtasks` value instead of
  double-encoding Go bytes as JSON.
- Organization user removal sends the provided users payload.
- Service desk customer removal uses `accountIds`, matching the Jira API.
- Issue-link creation returns the decoded server representation.
- Query and path values are consistently percent-encoded.
