-- {{< publications FILE.bib highlight="Family" >}}
-- Renders a BibTeX file as a year-grouped list. Each entry is a <details>
-- element: the citation is always visible; clicking it shows the abstract
-- and links. FILE is relative to the page that uses the shortcode.
-- An entry with  show = {no}  (or false/hide) is kept in the file but not listed.

local stringify = pandoc.utils.stringify
local EXTRA_LINKS = { { "pdf", "PDF" }, { "supplement", "Supplement" }, { "slides", "Slides" }, { "code", "Code" } }
local TYPE_LABELS = {
  ["article-journal"] = "Journal", ["paper-conference"] = "Conference", ["chapter"] = "Chapter",
  ["book"] = "Book", ["thesis"] = "Thesis", ["manuscript"] = "Manuscript", ["report"] = "Report",
}

local function esc(s)
  return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"))
end

local function read_file(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local s = f:read("a"); f:close(); return s
end

-- Pandoc's BibTeX reader drops non-standard fields, so read the link
-- fields (pdf, supplement, ...) straight from the file text.
local function extra_fields(raw)
  local by_key = {}
  for key, body in raw:gmatch("@%w+%s*{%s*([^,%s]+)%s*,(.-)\n}") do
    local fields = {}
    for _, pair in ipairs(EXTRA_LINKS) do
      local v = body:match("[\n,]%s*" .. pair[1] .. "%s*=%s*{([^}]*)}")
             or body:match("[\n,]%s*" .. pair[1] .. '%s*=%s*"([^"]*)"')
      if v then fields[pair[1]] = v end
    end
    local show = body:match("[\n,]%s*show%s*=%s*[{\"]%s*([^}\"]*)")
    if show then
      local v = show:lower():gsub("%s", "")
      fields.hidden = (v == "no" or v == "false" or v == "hide" or v == "0")
    end
    by_key[key] = fields
  end
  return by_key
end

local function initials(given)
  local out = {}
  for word in given:gmatch("[^%s]+") do
    local parts = {}
    for piece in word:gmatch("[^%-]+") do
      local first = piece:match(utf8.charpattern)
      if first then parts[#parts + 1] = first .. "." end
    end
    out[#out + 1] = table.concat(parts, "-")
  end
  return table.concat(out, " ")
end

local function format_authors(list, highlight)
  local names = {}
  for _, a in ipairs(list or {}) do
    local name
    if a.family then
      local family = stringify(a.family)
      name = family .. (a.given and (", " .. initials(stringify(a.given))) or "")
      name = esc(name)
      if highlight ~= "" and family == highlight then name = "<b>" .. name .. "</b>" end
    else
      name = esc(stringify(a.literal or a))
    end
    names[#names + 1] = name
  end
  return table.concat(names, ", ")
end

local function field(r, k) return r[k] and stringify(r[k]) or nil end

local function entry_html(r, extras, highlight)
  local kind = field(r, "keyword") or TYPE_LABELS[field(r, "type")] or "Other"
  local cite = format_authors(r.author, highlight)
  cite = cite .. ' <span class="pub-title">' .. esc(field(r, "title") or "") .. "</span>"
  local venue = field(r, "container-title") or field(r, "publisher")
  if venue then
    local v = " <em>" .. esc(venue) .. "</em>"
    local vol, iss, pg = field(r, "volume"), field(r, "issue"), field(r, "page")
    if vol then v = v .. ", " .. esc(vol) end
    if iss then v = v .. "(" .. esc(iss) .. ")" end
    if pg then v = v .. ", " .. esc((pg:gsub("(%d)%-(%d)", "%1–%2"))) end
    cite = cite .. "." .. v
  end
  cite = cite .. "."

  local links = {}
  local doi, url = field(r, "doi"), field(r, "url")
  if url then links[#links + 1] = '<a href="' .. esc(url) .. '">' .. (url:match("%.pdf$") and "PDF" or "Full text") .. "</a>" end
  if doi then links[#links + 1] = '<a href="https://doi.org/' .. esc(doi) .. '">DOI ' .. esc(doi) .. "</a>" end
  for _, pair in ipairs(EXTRA_LINKS) do
    if extras[pair[1]] then links[#links + 1] = '<a href="' .. esc(extras[pair[1]]) .. '">' .. pair[2] .. "</a>" end
  end

  local head = '<span class="pub-type">' .. esc(kind) .. '</span> <span class="pub-cite">' .. cite .. "</span>"
  local body = ""
  if r.abstract then
    body = pandoc.write(pandoc.Pandoc({ pandoc.Para(r.abstract) }), "html")
  end
  if #links > 0 then body = body .. '<p class="pub-links">' .. table.concat(links, " &middot; ") .. "</p>" end
  if body == "" then
    return '<div class="pub pub-flat">' .. head .. "</div>"
  end
  return '<details class="pub"><summary>' .. head .. '</summary><div class="pub-abs">' .. body .. "</div></details>"
end

return {
  ["publications"] = function(args, kwargs)
    local file = args[1] and stringify(args[1]) or "publications.bib"
    local highlight = kwargs["highlight"] and stringify(kwargs["highlight"]) or ""
    local path = pandoc.path.join({ pandoc.path.directory(quarto.doc.input_file), file })
    local raw = read_file(path)
    if not raw then
      quarto.log.error("publications: cannot read " .. path)
      return pandoc.Null()
    end
    local refs = pandoc.read(raw, "bibtex").meta.references or {}
    local extras = extra_fields(raw)

    local groups, order = {}, {}
    local items = {}
    for _, r in ipairs(refs) do
      if not (extras[stringify(r.id)] or {}).hidden then
        local issued = field(r, "issued") or ""
        local group = (field(r, "type") == "manuscript") and "In progress" or (issued:match("^(%d%d%d%d)") or "Undated")
        items[#items + 1] = { ref = r, issued = issued, group = group }
      end
    end
    table.sort(items, function(a, b) return a.issued > b.issued end)
    for _, it in ipairs(items) do
      if not groups[it.group] then groups[it.group] = {}; order[#order + 1] = it.group end
      table.insert(groups[it.group], it.ref)
    end
    table.sort(order, function(a, b)
      if a == "In progress" then return true elseif b == "In progress" then return false end
      return a > b
    end)

    local html = { '<div class="publications">',
      '<p class="pub-tools">' .. '<button type="button" class="btn btn-sm btn-outline-secondary pub-toggle">Show all abstracts</button></p>' }
    for _, g in ipairs(order) do
      html[#html + 1] = '<div class="pub-year"><h4>' .. esc(g) .. "</h4>"
      for _, r in ipairs(groups[g]) do
        html[#html + 1] = entry_html(r, extras[stringify(r.id)] or {}, highlight)
      end
      html[#html + 1] = "</div>"
    end
    html[#html + 1] = [[<script>
document.querySelectorAll(".pub-toggle").forEach(function (btn) {
  btn.addEventListener("click", function () {
    var all = btn.closest(".publications").querySelectorAll("details.pub");
    var open = btn.dataset.open !== "1";
    all.forEach(function (d) { d.open = open; });
    btn.dataset.open = open ? "1" : "0";
    btn.textContent = open ? "Hide all abstracts" : "Show all abstracts";
  });
});
</script></div>]]
    return pandoc.RawBlock("html", table.concat(html, "\n"))
  end
}
