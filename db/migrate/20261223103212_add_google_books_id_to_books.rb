class AddGoogleBooksIdToBooks < ActiveRecord::Migration[8.1]
  def change
    add_column :books, :google_books_id, :string, null: false
    add_index :books, :google_books_id, unique: true
  end
end
