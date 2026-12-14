# Preview at http://localhost:3000/rails/mailers/return_reminder_mailer
class ReturnReminderMailerPreview < ActionMailer::Preview
  def due_soon
    ReturnReminderMailer.due_soon(sample_borrowing)
  end

  def due_today
    ReturnReminderMailer.due_today(sample_borrowing)
  end

  private

  def sample_borrowing
    Borrowing.new(
      book: Book.new(serial_number: "100001", title: "Dune", author: "Frank Herbert"),
      reader: Reader.new(card_number: "200001", name: "Ann Reader", email: "ann@example.com"),
      borrowed_at: 27.days.ago, due_at: 3.days.from_now
    )
  end
end
