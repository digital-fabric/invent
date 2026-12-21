# ## /files/** Invent File Controller
#
#
require 'securerandom'
require 'invent'

# Foobar
# Invent = import '/_lib/invent'
Layout = import '/_layout/default'

template = Layout.apply { |info:|
  div(class: 'header', data_init: "@get('?update')") {
    a('←', href: '/')
    span {
      a info[:rel_path], href: "zed://file#{info[:path]}"
    }
  }
  div(id: 'content', class: 'content') {
    render info[:renderer]
  }
#   script <<~JS
#     async function inventCopyTextToClipboard(text) {
#       try {
#         await navigator.clipboard.writeText(text);
#       } catch {
#         const textarea = document.createElement("textarea");
#         textarea.value = text;
#         textarea.setAttribute("readonly", "");
#         textarea.style.position = "fixed";
#         textarea.style.opacity = "0";
#         document.body.appendChild(textarea);
#         textarea.select();
#         document.execCommand("copy");
#         textarea.remove();
#       }
#     }
# 
#     document.addEventListener('click', async (event) => {
#       const button = event.target.closest('.copy-btn');
#       console.log('button', button);
#       if (!button) return;
# 
#       const text = button.parentElement.parentElement.textContent;
#       console.log('text', button);
#       await inventCopyTextToClipboard(text);
#     });
#   JS
}

patch_template = ->(info:) {
  div(id: 'content', class: 'content') {
    render info[:renderer]
  }
}

ROOT = @env[:invent_root]

@file_updates = @machine.broadcaster
root_prefix = "#{ROOT}/"
file_watcher = @machine.spin do
  @machine.file_watch(ROOT, UM::IN_CREATE | UM::IN_DELETE | UM::IN_CLOSE_WRITE) { |e|
    @file_updates.broadcast(e[:fn].gsub(root_prefix, ''))
  }
end
on_unload { @machine.terminate(file_watcher) }

def file_info(path)
  abs_path = File.join(ROOT, path)
  {
    rel_path: path,
    path: abs_path,
  }
end

def prepare_renderer(info)
  t0 = Time.now
  info[:content] = IO.read(info[:path])
  sections = Invent::Document.get_sections(info[:path])
  info[:renderer] = Invent::Render.make_renderer(sections, root: ROOT)
  t1 = Time.now
  puts "* generate renderer elapsed: #{t1 - t0}"
end

export ->(req) {
  info = file_info(req.rel_path)
  raise Error.not_found if !info

  if req.query['update']
    req.respond_sse {
      @file_updates.each { |fn|
        next if fn != req.rel_path

        prepare_renderer(info)
        html = Papercraft.html(patch_template, info:)
        req.send_ds_html_patch(html)
      }
    }
  else
    prepare_renderer(info)
    t0 = Time.now
    html = Papercraft.html(template, info:)
    t1 = Time.now
    puts "* render elapsed: #{t1 - t0}"
    
    req.respond_html(html)
  end
}
