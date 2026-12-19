# ## /files/** Invent File Controller
# 
# 
require 'securerandom'

# Foobar
Invent = import '/_lib/invent'
Layout = import '/_layout/default'

template = Layout.apply { |info:|
  div(class: 'header') {
    a('←', href: '/')
    span {
      a info[:rel_path], href: "zed://file#{info[:path]}"
    }
  }
  div(class: 'content') {
    render info[:renderer]
  }
  script <<~JS

    async function inventCopyTextToClipboard(text) {
      try {
        await navigator.clipboard.writeText(text);
      } catch {
        const textarea = document.createElement("textarea");
        textarea.value = text;
        textarea.setAttribute("readonly", "");
        textarea.style.position = "fixed";
        textarea.style.opacity = "0";
        document.body.appendChild(textarea);
        textarea.select();
        document.execCommand("copy");
        textarea.remove();
      }
    }

    document.addEventListener('click', async (event) => {
      const button = event.target.closest('.copy-btn');
      console.log('button', button);
      if (!button) return;

      const text = button.parentElement.parentElement.textContent;
      console.log('text', button);
      await inventCopyTextToClipboard(text);
    });
  JS
}

ROOT = @env[:invent_root]

def file_info(path)
  abs_path = File.join(ROOT, path)
  {
    rel_path: path,
    path: abs_path,
    content: IO.read(abs_path)
  }
end


export ->(req) {
  info = file_info(req.rel_path)
  raise Error.not_found if !info

  t0 = Time.now
  info[:renderer] = Invent.make_live_renderer(info[:path], root: ROOT)

  # workaround for Papercraft not being able to compile eval'd templates
  ast = Steadfast.to_ast(info[:renderer])
  src = Invent.format_src(Steadfast.to_source(ast))
  tmp_fn = "/tmp/live-#{SecureRandom.hex(8)}.rb"
  IO.write(tmp_fn, src)
  info[:renderer] = eval(IO.read(tmp_fn), binding, tmp_fn)

  t1 = Time.now
  process_time = t1 - t0

  html = Papercraft.html(template, info:)
  t2 = Time.now
  render_time = t2 - t1

  pp(fn: tmp_fn, process_time:, render_time:)

  req.respond_html(html)
}