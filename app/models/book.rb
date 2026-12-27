class Book < ApplicationRecord
  has_many :reviews, dependent: :destroy

  validates :title, presence: true
  validates :author, presence: true
  validates :isbn, length: { is: 13 }, allow_blank: true
  validates :google_books_id, presence: true, uniqueness: true
end
