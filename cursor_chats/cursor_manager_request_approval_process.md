# Manager request approval process
_Exported on 3/2/2026 at 16:17:49 EST from Cursor (2.5.26)_

---

**User**

who approves a managers request ? 

---

**Cursor**

Let me check the policy and controller logic to answer that.

Let me also check the User model to see how the manager relationship works.

Based on the code, here's how approval works:

The `approve?` policy (line 26–28 in `time_off_request_policy.rb`) delegates to `manager_or_admin?`:

```52:54:app/policies/time_off_request_policy.rb
  def manager_or_admin?
    user.admin? || record.user.manager_id == user.id
  end
```

This means a time off request can only be approved by:

1. **An admin** in the same company, or
2. **The request owner's direct manager** (`record.user.manager_id == user.id`)

**So for a manager's request specifically:** only their own manager (if they have one assigned via `manager_id`) or a company admin can approve it. There is no special self-approval or peer-manager logic.

If a manager has **no manager assigned** (`manager_id` is `nil`), then **only an admin** can approve their request.

---

**User**

in the swagger there is drop down with servers 
 and it shows 1 entry with  http://{defaultHost} 
  that seems off 
 can you fix ? 

---

**Cursor**

Let me find the Swagger/OpenAPI configuration files.

Found it. The `servers` section in `swagger/v1/swagger.yaml` uses an OpenAPI variable template (`{defaultHost}`), which is what produces that odd dropdown. The fix is to replace it with concrete server URLs.

Now let me also check if there's a `swagger_helper.rb` spec file that generates this YAML, since rswag typically regenerates it from specs. If so, we need to fix the source of truth too.

There's no `swagger_helper.rb` or spec-based generator — the YAML file is maintained directly. The fix is in place.

**What changed:** Replaced the variable-based server URL `http://{defaultHost}` with a straightforward `http://localhost:3000` with a "Local development" description. The Swagger UI dropdown will now show a clean, usable URL instead of the confusing template placeholder.

If you later deploy this to a staging or production environment, you can add additional entries like:

```yaml
servers:
- url: http://localhost:3000
  description: Local development
- url: https://api.yourapp.com
  description: Production
```

---

**User**

lets say you can't cancel a cancled request or even edit one 
 and a manager should not be able to approve a canceled request either 

---

**Cursor**

Let me look at the model to understand the current guards, and the controller actions for approve/deny.

Now let me check the show view for the buttons and the approve/deny services.

Good catch. The app uses Discard for cancellation (`discarded?`), but the model guard methods don't account for it. A discarded request with `status: :pending` would still pass the `pending?` check, allowing approve/deny/edit/cancel on cancelled requests.

Here's what needs fixing:

1. **Model** — add `!discarded?` to all guard methods
2. **Controller** — add `approvable?`/`deniable?` guards to the `approve`/`deny` actions (they're missing entirely)

Now add guards to the `approve` and `deny` controller actions.

Now let me run the existing tests to make sure nothing is broken.

All 73 tests pass. Here's a summary of the changes:

**Model (`time_off_request.rb`)** — Added `!discarded?` to all four guard methods:
- `editable?` — cancelled requests can no longer be edited
- `cancellable?` — cancelled requests can't be cancelled again
- `approvable?` — cancelled requests can't be approved
- `deniable?` — cancelled requests can't be denied

**Controller (`time_off_requests_controller.rb`)** — Added early-return guards to `approve` and `deny` actions, matching the pattern already used by `edit`, `update`, and `destroy`. Previously these actions had no state guard at all — they relied solely on the service's `pending?` check, which doesn't account for the discarded state.

The **view** was already correct — it checks `approvable?` before rendering the manager action buttons, so with the model fix those buttons will automatically be hidden for cancelled requests.

---

**User**

do we need a test for that ? 
 like that a manager cant approve a cancelled request 

---

**Cursor**

Yes, let me check the existing tests to see what's already covered and where to add the new test.

There are tests for the guard methods and manager actions, but nothing covers the cancelled (discarded) scenario. I'll add tests at both layers — model and integration.

Now add the integration tests for manager attempting to approve/deny a cancelled request.

All 79 tests pass (6 new). Here's what was added:

**Model tests** (4 new) — verify that discarded requests return `false` for all four guard methods:
- `editable?`
- `cancellable?`
- `approvable?`
- `deniable?`

**Integration tests** (2 new) — verify that a manager hitting the approve/deny endpoints on a cancelled request gets redirected with the appropriate alert and the status remains unchanged:
- "manager cannot approve a cancelled request"
- "manager cannot deny a cancelled request"

