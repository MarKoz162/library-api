# Library API

A JSON API for library staff to manage books, readers and loans, with email reminders before a book is due.

Ruby 3.4, Rails 8.1 (API only), PostgreSQL 17, Solid Queue, Minitest.

## Running

```bash
docker compose up
```

The API runs at http://localhost:3000. The database is created and filled with sample data on the first start.

To run it without Docker you need PostgreSQL running locally:

```bash
bin/rails db:prepare
bin/rails server
bin/jobs   # in a second terminal: runs background jobs and the reminders
```

## Tests

```bash
bin/rails test
```

## API

Errors have the form `{"errors": ["..."]}`, with status 400 (bad request), 404 (not found) or 422 (validation failed).

| Request | Description |
|---|---|
| `GET /books` | All books, each with `status` (`available` / `borrowed`) and the current loan |
| `GET /books/:id` | One book with its full borrowing history, newest first |
| `POST /books` | Add a book: `{"serial_number": "123456", "title": "...", "author": "..."}` |
| `DELETE /books/:id` | Delete a book (refused while it is borrowed) |
| `POST /books/:id/borrow` | Lend a book for 30 days: `{"card_number": "100001"}` |
| `POST /books/:id/return` | Return a book |
| `GET /readers` | All readers |
| `GET /readers/:id` | One reader |
| `POST /readers` | Add a reader: `{"card_number": "123456", "name": "...", "email": "..."}` |

Examples with the sample data:

```bash
curl localhost:3000/books
curl localhost:3000/books/1
curl -X POST localhost:3000/books/2/borrow -H "Content-Type: application/json" -d '{"card_number": "100002"}'
curl -X POST localhost:3000/books/2/return
```

## Reminders

Every hour from 8:00 to 23:00 (Europe/Warsaw) a job sends each open loan two reminders: one 3 days before the due date and one on the due date. Each loan records which reminders it got, so every reminder goes out once, and one missed while the app was down goes out on the next run. A due-date reminder is skipped once that day has passed. No real emails are sent: each email is printed to the log and saved in `tmp/mails/` (inside the container with Docker).

- Preview the emails at http://localhost:3000/rails/mailers
- Run the job now: `docker compose exec web bin/rails runner "SendReturnRemindersJob.perform_now"`

The sample data contains one loan due in 3 days and one due today, so the first run sends both emails on the day the database is created. `docker compose down -v` starts fresh.

## Design decisions

- **Each book is one physical copy.** Several copies of the same title are separate books with their own serial numbers.
- **Loans live in their own table** (`borrowings`). A book is borrowed when it has a loan without `returned_at`. The same table gives the history, so the current state and the history can't disagree.
- **A copy can't be lent twice.** Borrow, return and delete lock the book's row, so requests for the same copy run one after another. A partial unique index on open loans backs this up in the database.
- **A due date is a whole day.** A loan becomes overdue the day after its due date, the same rule the reminders use.
- **One time zone for the library** (Europe/Warsaw), for due dates and the reminder schedule, wherever the server runs.
- **Reminders use Solid Queue**, built into Rails 8, so no Redis or extra container is needed. In Docker it runs inside the web process.
- **Malformed JSON** is handled in `ApplicationController#process_action`, because Rails parses the body before `rescue_from` applies.
- **No extra gems** beyond the Rails defaults, with Jbuilder enabled. Tests use plain Minitest with two small helpers instead of fixtures or FactoryBot.

## Limitations and ideas

- `GET /books` has no pagination.
- Deleting a book also deletes its history. A soft delete would keep it.
