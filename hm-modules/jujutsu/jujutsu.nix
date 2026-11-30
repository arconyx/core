{
  lib,
  config,
  ...
}:
{
  options.arcworks.jujutsu.enable = lib.mkEnableOption "Enable jujutsu and related configuration";

  config = lib.mkIf config.arcworks.jujutsu.enable {
    programs.jujutsu = {
      enable = true;
      settings =
        let
          user = config.programs.git.settings.user or { };
        in
        {
          git = {
            private-commits = "description(glob:'wip:*') | description(glob:'private:*') | description(glob:'broken:*')";
          };

          fix.tools = {
            nix-fmt = {
              command = [
                "nix"
                "fmt"
                "--no-update-lock-file"
              ];
            };
          };

          revsets = {
            bookmark-advance-to = "closest_pushable(@)";
          };

          revset-aliases = {
            # Closest revision that is mutable, described and either non-empty or a merge
            "closest_pushable(to)" = ''
              heads(::to & mutable() & ~description(exact:"") & (~empty() | merges()))
            '';
          };

          templates = {
            log = "log_oneline";
            file_annotate = ''
              join(" ",
                commit.change_id().shortest(8),
                truncate_end(5, commit_timestamp(commit).local().ago()),
                truncate_end(32, pad_end(32, join(" ",
                  commit.author().name(),
                  commit.description().first_line()
                ))),
                pad_start(4, line_number),
              ) ++ ": " ++ content
            '';
          };

          template-aliases = {
            log_oneline = "log_oneline(self)";
            "log_oneline(commit)" = ''
              if(
                commit.root(),
                format_root_commit(commit),
                label(
                  separate(" ",
                    if(commit.current_working_copy(), "working_copy"),
                    if(commit.immutable(), "immutable", "mutable"),
                    if(commit.conflict(), "conflicted")
                  ),
                  concat(
                    separate(" ",
                      format_short_change_id_with_change_offset(commit),
                      if(!commit.mine(), format_short_signature_oneline(commit.author())),
                      truncate_end(5, commit_timestamp(commit).ago()),
                      commit.bookmarks(),
                      commit.tags(),
                      commit.working_copies(),
                      if(commit.conflict(), label("conflict", "conflict")),
                      if(config("ui.show-cryptographic-signatures").as_boolean(),
                        format_short_cryptographic_signature(commit.signature())),
                      if(commit.empty(), label("empty", "(empty)")),
                      if(commit.description(),
                        commit.description().first_line(),
                        label(if(commit.empty(), "empty"), description_placeholder),
                      ),
                      if(commit.description().lines().len() > 1,
                        "◀"
                      ),
                    ) ++ "\n",
                  ),
                )
              )
            '';
            "format_short_signature_oneline(signature)" =
              "coalesce(signature.name(), signature.email().local(), email_placeholder)";
          };

          user = lib.mkIf (user ? name && user ? email) {
            name = user.name;
            email = user.email;
          };

        };
    };

    programs.jjui = {
      enable = true;
      settings = {
        revisions = {
          template = "builtin_log_comfortable";
        };
      };
    };

    programs.fish.functions = {
      fish_jj_prompt = {
        body = builtins.readFile ./fish_jj_prompt.fish;
        description = "Write out the jj prompt";
      };
      fish_vcs_prompt = {
        body = builtins.readFile ./fish_vcs_prompt.fish;
        description = "Print all vcs prompts";
      };
      push-with-checks = {
        body = ''
          nix flake check --all-systems
          if test $status = 0
            jj git push $argv
          end
        '';
        wraps = "jj git push";
      };
    };
  };
}
