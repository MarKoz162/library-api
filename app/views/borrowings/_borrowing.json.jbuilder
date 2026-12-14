json.extract! borrowing, :id, :borrowed_at, :due_at, :returned_at
json.overdue borrowing.overdue?
json.reader { json.partial! "readers/reader", reader: borrowing.reader }
