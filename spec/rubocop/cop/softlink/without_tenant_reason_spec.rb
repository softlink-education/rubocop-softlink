# frozen_string_literal: true

RSpec.describe RuboCop::Cop::Softlink::WithoutTenantReason, :config do
  let(:message) do
    "`ActsAsTenant.without_tenant` needs a comment on the line above or at the end of the line " \
      "saying why tenant scoping is bypassed."
  end

  context "when acts_as_tenant is in the target Gemfile.lock" do
    let(:gem_versions) { { "acts_as_tenant" => "2.3.4" } }

    it "fires on a bare block call" do
      expect_offense(<<~RUBY)
        ActsAsTenant.without_tenant { Account.count }
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message}
      RUBY
    end

    it "fires on the call without a block and on ::ActsAsTenant" do
      expect_offense(<<~RUBY)
        ::ActsAsTenant.without_tenant
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message}
      RUBY
    end

    it "accepts a comment on the line directly above" do
      expect_no_offenses(<<~RUBY)
        # Platform-wide report.
        ActsAsTenant.without_tenant { Account.count }
      RUBY
    end

    it "accepts a comment at the end of the same line" do
      expect_no_offenses(<<~RUBY)
        ActsAsTenant.without_tenant do # platform-wide report
          Account.count
        end
      RUBY
    end

    it "does not accept a comment two lines above" do
      expect_offense(<<~RUBY)
        # too far away

        ActsAsTenant.without_tenant { Account.count }
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message}
      RUBY
    end

    it "does not accept a comment on the line below or inside the block" do
      expect_offense(<<~RUBY)
        ActsAsTenant.without_tenant do
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message}
          # inside
          Account.count
        end
      RUBY
    end

    it "does not accept the end-of-line comment of the previous statement" do
      expect_offense(<<~RUBY)
        x = 1 # explains x
        ActsAsTenant.without_tenant { Account.count }
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message}
      RUBY
    end

    it "does not accept an empty comment" do
      expect_offense(<<~RUBY)
        #
        ActsAsTenant.without_tenant { Account.count }
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{message}
      RUBY
    end

    it "ignores other receivers" do
      expect_no_offenses("Other.without_tenant { 1 }")
    end
  end

  context "when acts_as_tenant is absent from the target Gemfile.lock" do
    let(:gem_versions) { {} }

    it "does not run at all" do
      expect_no_offenses("ActsAsTenant.without_tenant { Account.count }")
    end
  end

  context "when running through the default configuration", :isolated_environment do
    include RubocopRunner

    before do
      write_project("app/models/report.rb" => "ActsAsTenant.without_tenant { 1 }\n")
    end

    it "is silent without acts_as_tenant in the project's lockfile" do
      expect(run_rubocop("Softlink/WithoutTenantReason")).to be_empty
    end

    it "fires once acts_as_tenant is in the project's lockfile" do
      write_lockfile("acts_as_tenant")

      expect(run_rubocop("Softlink/WithoutTenantReason").size).to eq(1)
    end
  end
end
