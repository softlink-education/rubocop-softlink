# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Softlink::BeforeActionSetter, :config do
  it "flags the canonical finder setter" do
    expect_offense(<<~RUBY)
      class PostsController < ApplicationController
        before_action :set_post
                      ^^^^^^^^^ `set_post` only assigns an instance variable: use a memoized private reader instead.

        private

        def set_post
          @post = Post.find(params[:id])
        end
      end
    RUBY
  end

  it "flags an ||= setter" do
    expect_offense(<<~RUBY)
      class PostsController < ApplicationController
        before_action :set_post
                      ^^^^^^^^^ `set_post` only assigns an instance variable: use a memoized private reader instead.

        def set_post
          @post ||= Post.find(params[:id])
        end
      end
    RUBY
  end

  it "flags the prepend and append variants" do
    expect_offense(<<~RUBY)
      class PostsController < ApplicationController
        prepend_before_action :set_post
                              ^^^^^^^^^ `set_post` only assigns an instance variable: use a memoized private reader instead.
        append_before_action :set_post, only: :show
                             ^^^^^^^^^ `set_post` only assigns an instance variable: use a memoized private reader instead.

        def set_post
          @post = Post.find(params[:id])
        end
      end
    RUBY
  end

  it "flags only the setter among several filter names" do
    expect_offense(<<~RUBY)
      class PostsController < ApplicationController
        before_action :require_login, :set_post, only: [:show]
                                      ^^^^^^^^^ `set_post` only assigns an instance variable: use a memoized private reader instead.

        def require_login
          redirect_to login_path unless current_user
        end

        def set_post
          @post = Post.find(params[:id])
        end
      end
    RUBY
  end

  it "does not flag a bare-call guard" do
    expect_no_offenses(<<~RUBY)
      class PostsController < ApplicationController
        before_action :verify

        def verify
          require_login
        end
      end
    RUBY
  end

  it "does not flag guards that raise, render, redirect, head or authorize" do
    expect_no_offenses(<<~RUBY)
      class PostsController < ApplicationController
        before_action :a, :b, :c, :d, :e

        def a
          raise Forbidden unless admin?
        end

        def b
          render(:gone)
        end

        def c
          redirect_to(root_path)
        end

        def d
          head(:forbidden)
        end

        def e
          authorize(Post)
        end
      end
    RUBY
  end

  it "does not flag an assignment whose value authorizes, raises, renders or redirects" do
    expect_no_offenses(<<~RUBY)
      class PostsController < ApplicationController
        before_action :a, :b, :c

        def a
          @post = authorize(Post.find(params[:id]))
        end

        def b
          @post ||= Post.find_by(id: params[:id]) || raise(NotFound)
        end

        def c
          @post = redirect_to(root_path)
        end
      end
    RUBY
  end

  it "does not flag a body with more than one statement" do
    expect_no_offenses(<<~RUBY)
      class PostsController < ApplicationController
        before_action :set_post

        def set_post
          @post = Post.find(params[:id])
          authorize @post
        end
      end
    RUBY
  end

  it "does not flag a filter defined elsewhere" do
    expect_no_offenses(<<~RUBY)
      class PostsController < ApplicationController
        before_action :set_post
      end
    RUBY
  end

  it "does not flag a filter defined in a different class" do
    expect_no_offenses(<<~RUBY)
      class PostsController < ApplicationController
        before_action :set_post

        class Other
          def set_post
            @post = 1
          end
        end
      end
    RUBY
  end
end
