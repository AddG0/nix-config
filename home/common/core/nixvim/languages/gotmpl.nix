{
  config,
  lib,
  ...
}:
lib.mkIf config.languages.gotmpl.enable {
  # Neovim gives `.tmpl` the unhighlighted `template` ft; the language around the {{ }} comes from the name before `.tmpl`.
  extraConfigLua = ''
    vim.filetype.add({ extension = { tmpl = "gotmpl" } })
    vim.treesitter.query.add_directive("inject-go-tmpl!", function(_, _, source, _, metadata)
      if type(source) ~= "number" then return end
      local base = vim.fs.basename(vim.api.nvim_buf_get_name(source)):match("^(.+)%.tmpl$")
      local ft = base and vim.filetype.match({ filename = base })
      metadata["injection.language"] = ft and vim.treesitter.language.get_lang(ft)
    end, { force = true })
  '';

  extraFiles."queries/gotmpl/injections.scm".text = ''
    ;; extends

    ((text) @injection.content
      (#inject-go-tmpl!)
      (#set! injection.combined))
  '';
}
