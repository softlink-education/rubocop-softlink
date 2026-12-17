# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Softlink::BelongsToWithoutIndex, :config, :isolated_environment, :schema do
  def message(name, table, column)
    "`belongs_to :#{name}` has no index on `#{table}` leading with `#{column}` in db/schema.rb."
  end

  let(:posts_message) { message("author", "posts", "author_id") }

  context "with a schema" do
    before do
      write_schema(<<~RUBY)
        create_table "posts", force: :cascade do |t|
          t.integer "author_id"
          t.integer "editor_id"
          t.integer "reviewer_id"
          t.integer "owner_id"
          t.string "owner_type"
          t.index ["owner_id"], name: "i_owner_id_only"
          t.index ["editor_id", "created_at"], name: "i_editor_created"
          t.index ["created_at", "reviewer_id"], name: "i_created_reviewer"
        end
        create_table "comments", force: :cascade do |t|
          t.integer "post_id"
          t.integer "target_id"
          t.string "target_type"
          t.integer "lowered_id"
          t.index ["target_type", "target_id"], name: "i_target"
          t.index "lower(lowered_id)", name: "i_expression"
        end
        create_table "tags", force: :cascade do |t|
          t.integer "owner_id"
          t.integer "foreign_owner_id"
          t.index "lower(foreign_owner_id)", name: "i_foreign_expression"
        end
        add_index "comments", ["post_id"], name: "i_post"
      RUBY
    end

    it "flags an unindexed foreign key" do
      expect_offense(<<~RUBY)
        class Post < ApplicationRecord
          belongs_to :author
          ^^^^^^^^^^^^^^^^^^ #{posts_message}
        end
      RUBY
    end

    it "passes an indexed foreign key" do
      expect_no_offenses(<<~RUBY)
        class Comment < ApplicationRecord
          belongs_to :post
        end
      RUBY
    end

    it "honours foreign_key:" do
      expect_no_offenses(<<~RUBY)
        class Post < ApplicationRecord
          belongs_to :writer, foreign_key: :editor_id
        end
      RUBY
    end

    it "flags an unindexed foreign key given through foreign_key:" do
      expect_offense(<<~RUBY)
        class Post < ApplicationRecord
          belongs_to :writer, foreign_key: "author_id"
          ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message("writer", "posts", "author_id")}
        end
      RUBY
    end

    it "passes a composite index leading with the foreign key" do
      expect_no_offenses(<<~RUBY)
        class Post < ApplicationRecord
          belongs_to :editor
        end
      RUBY
    end

    it "flags a composite index that does not lead with the foreign key" do
      expect_offense(<<~RUBY)
        class Post < ApplicationRecord
          belongs_to :reviewer
          ^^^^^^^^^^^^^^^^^^^^ #{message("reviewer", "posts", "reviewer_id")}
        end
      RUBY
    end

    it "passes a polymorphic association whose index leads with the foreign key" do
      expect_no_offenses(<<~RUBY)
        class Post < ApplicationRecord
          belongs_to :owner, polymorphic: true
        end
      RUBY
    end

    it "passes a polymorphic association with the Rails default [type, id] index" do
      expect_no_offenses(<<~RUBY)
        class Comment < ApplicationRecord
          belongs_to :target, polymorphic: true
        end
      RUBY
    end

    it "does not treat a type-first index as covering a non-polymorphic association" do
      expect_offense(<<~RUBY)
        class Comment < ApplicationRecord
          belongs_to :target
          ^^^^^^^^^^^^^^^^^^ #{message("target", "comments", "target_id")}
        end
      RUBY
    end

    it "is silent when an expression index mentions the foreign key" do
      expect_no_offenses(<<~RUBY)
        class Comment < ApplicationRecord
          belongs_to :lowered
        end
      RUBY
    end

    it "does not let an expression index on a longer column name hide a missing index" do
      expect_offense(<<~RUBY)
        class Tag < ApplicationRecord
          belongs_to :owner
          ^^^^^^^^^^^^^^^^^ #{message("owner", "tags", "owner_id")}
        end
      RUBY
    end

    it "is silent when the table is not in the schema" do
      expect_no_offenses(<<~RUBY)
        class Unknown < ApplicationRecord
          belongs_to :author
        end
      RUBY
    end

    it "is silent when the column is not in the table (STI subclass)" do
      expect_no_offenses(<<~RUBY)
        class Post < ApplicationRecord
          belongs_to :nobody
        end
      RUBY
    end

    it "is silent for a custom table_name whose table lacks the column" do
      expect_no_offenses(<<~RUBY)
        class Thing < ApplicationRecord
          self.table_name = "comments"
          belongs_to :author
        end
      RUBY
    end

    it "uses a custom table_name when it is in the schema" do
      expect_offense(<<~RUBY)
        class Thing < ApplicationRecord
          self.table_name = "posts"
          belongs_to :author
          ^^^^^^^^^^^^^^^^^^ #{message("author", "posts", "author_id")}
        end
      RUBY
    end

    it "is silent for a class that is not Active Record" do
      expect_no_offenses(<<~RUBY)
        class Plain
          belongs_to :author
        end

        module Concern
          belongs_to :author
        end
      RUBY
    end

    it "is silent for a non-literal foreign_key" do
      expect_no_offenses(<<~RUBY)
        class Post < ApplicationRecord
          belongs_to :author, foreign_key: COLUMN
        end
      RUBY
    end
  end

  context "without db/schema.rb" do
    it "is silent and does not crash" do
      expect_no_offenses(<<~RUBY)
        class Post < ApplicationRecord
          belongs_to :author
        end
      RUBY
    end
  end
end
