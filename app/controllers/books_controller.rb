class BooksController < ApplicationController
  def create
    isbn = google_books_params[:isbn]
    google_books_id = google_books_params[:google_books_id]

    if google_books_id.blank?
      flash.now[:danger] = 'もう一度選択してください'
      render :search, status: :unprocessable_content
      return
    end

    book_by_isbn = Book.find_by(isbn: isbn) if isbn.present?
    book_by_google_id = Book.find_by(google_books_id: google_books_id)

    # 識別子の競合チェック
    if book_by_isbn.present? && book_by_google_id.present? && book_by_isbn != book_by_google_id
      flash.now[:danger] = '書籍情報が一致しません'
      render :search, status: :unprocessable_content
      return
    end

    # 識別子の不一致チェック
    if isbn_mismatch?(book_by_google_id, isbn)
      flash.now[:danger] = '書籍情報が一致しません'
      render :search, status: :unprocessable_content
      return
    end

    @book = book_by_isbn || book_by_google_id

    # 同時登録への対策
    begin
      @book ||= Book.create(google_books_params)
    rescue ActiveRecord::RecordNotUnique
      @book = Book.find_by(google_books_id: google_books_id)

      if isbn_mismatch?(@book, isbn)
        flash.now[:danger] = '書籍情報が一致しません'
        render :search, status: :unprocessable_content
        return
      end
    end

    if @book&.persisted?
      redirect_to new_review_path(book_id: @book.id)
    else
      flash.now[:danger] = 'もう一度選択してください'
      render :search, status: :unprocessable_content
    end
  end

  def search
    @query = params[:query]

    return if @query.blank?

    begin
      data = GoogleBooksClient.search(@query)
    rescue Faraday::Error
      @error_message = '通信に失敗しました'
      return
    end

    review_ids_by_google_books_id = current_user.books.pluck(:google_books_id, 'reviews.id').to_h
    review_ids_by_isbn = current_user.books.where.not(isbn: [nil, '']).pluck(:isbn, 'reviews.id').to_h
    @book_data = (data['items'] || []).map do |book|
      identifiers = book['volumeInfo']['industryIdentifiers'] || []
      isbn_data = identifiers.find do |item|
        item['type'] == 'ISBN_13'
      end
      isbn = isbn_data&.[]('identifier')
      {
        title: book['volumeInfo']['title'],
        author: book['volumeInfo']['authors']&.first,
        image_link: book.dig('volumeInfo', 'imageLinks', 'thumbnail'),
        info_link: book['volumeInfo']['infoLink'],
        published_at: book['volumeInfo']['publishedDate'],
        google_books_id: book['id'],
        isbn: isbn,
        review_id: review_ids_by_isbn[isbn] || review_ids_by_google_books_id[book['id']]
      }
    end
  end

  private

  def google_books_params
    params.expect(
      book: %i[title author info_link image_link published_at isbn google_books_id]
    )
  end

  def isbn_mismatch?(book, isbn)
    book.present? && book.isbn.present? && isbn.present? && book.isbn != isbn
  end
end
