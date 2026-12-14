json.extract! book, :id, :serial_number, :title, :author
json.status book.borrowed? ? "borrowed" : "available"

if book.current_borrowing
  json.current_borrowing { json.partial! "borrowings/borrowing", borrowing: book.current_borrowing }
else
  json.current_borrowing nil
end
