class ReturnReminderMailer < ApplicationMailer
  def due_soon(borrowing)
    @borrowing = borrowing
    mail to: borrowing.reader.email, subject: "Reminder: \"#{borrowing.book.title}\" is due on #{borrowing.due_at.to_date.to_fs(:long)}"
  end

  def due_today(borrowing)
    @borrowing = borrowing
    mail to: borrowing.reader.email, subject: "Reminder: \"#{borrowing.book.title}\" is due today"
  end
end
