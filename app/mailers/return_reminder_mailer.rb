class ReturnReminderMailer < ApplicationMailer
  def due_soon(borrowing)
    @borrowing = borrowing
    mail to: borrowing.reader.email, subject: "Reminder: \"#{borrowing.book.title}\" is due in #{Borrowing::REMINDER_DAYS_BEFORE_DUE} days"
  end

  def due_today(borrowing)
    @borrowing = borrowing
    mail to: borrowing.reader.email, subject: "Reminder: \"#{borrowing.book.title}\" is due today"
  end
end
