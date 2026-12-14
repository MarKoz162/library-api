# Sample data for trying the API. Safe to run more than once.

ann = Reader.find_or_create_by!(card_number: "100001") do |reader|
  reader.name = "Ann Nowak"
  reader.email = "ann@example.com"
end

bob = Reader.find_or_create_by!(card_number: "100002") do |reader|
  reader.name = "Bob Kowalski"
  reader.email = "bob@example.com"
end

books = [
  [ "000001", "Dune", "Frank Herbert" ],
  [ "000002", "Dune", "Frank Herbert" ],
  [ "000003", "The Hobbit", "J.R.R. Tolkien" ],
  [ "000004", "1984", "George Orwell" ]
].map do |serial_number, title, author|
  Book.find_or_create_by!(serial_number: serial_number) do |book|
    book.title = title
    book.author = author
  end
end

dune, _dune_second_copy, hobbit, nineteen_eighty_four = books

if Borrowing.none?
  # Due in 3 days: gets the "due soon" reminder.
  dune.borrowings.create!(reader: ann, borrowed_at: 27.days.ago)
  # Due today: gets the "due today" reminder.
  hobbit.borrowings.create!(reader: bob, borrowed_at: 30.days.ago)
  # Already returned: shows up only in the book's history.
  nineteen_eighty_four.borrowings.create!(reader: ann, borrowed_at: 60.days.ago, returned_at: 45.days.ago)
end
