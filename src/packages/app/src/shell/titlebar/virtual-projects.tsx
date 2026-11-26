import { Schema } from "effect"
import { createSignal, For, type JSX } from "solid-js"
import { reconcile } from "solid-js/store"
import { Button } from "@opencode/ui/button"
import { useDialog } from "@opencode/ui/context/dialog"
import { Dialog, DialogBody, DialogFooter, DialogHeader, DialogTitleGroup } from "@opencode/ui/dialog"
import { Icon } from "@opencode/ui/icon"
import { IconButton } from "@opencode/ui/icon-button"
import { Menu } from "@opencode/ui/menu"
import { TextInput } from "@opencode/ui/text-input"
import { uuid } from "@opencode/util/uuid"
import { useLanguage } from "@/runtime/i18n/language"
import { Persistence } from "@/runtime/persistence/schema"
import { Persist, persisted } from "@/runtime/persistence/storage"

const VIRTUAL_PROJECT_PREFIX = "vp:"

// Folder IDs are prefixed with `vp:`, so this sentinel cannot collide with one in the menu's radio group.
const OTHER_PROJECT = "other"

const Folder = Persistence.struct({
  id: Schema.String,
  name: Schema.String,
})

const VirtualProjectsState = Persistence.struct({
  folders: Persistence.array(Folder),
  assignments: Persistence.record(Schema.String),
})

export type VirtualProject = { id: string; name: string }

/** One session row, on one server. Virtual folders only ever point at a real session. */
export function sessionRowKey(server: string, sessionID: string) {
  return `${server}\u0000${sessionID}`
}

export function isVirtualProjectID(id: string) {
  return id.startsWith(VIRTUAL_PROJECT_PREFIX)
}

/** The virtual folder layer: folders, their session assignments and the operations both surfaces share. */
export function createVirtualProjects() {
  const language = useLanguage()

  const dialog = useDialog()

  const [state, setState] = persisted(Persist.global("virtual-projects"), VirtualProjectsState, {
    folders: [],
    assignments: {},
  })

  const enabled = () => state.folders.length > 0

  const folders = () => state.folders

  const folder = (id: string) => state.folders.find((item) => item.id === id)

  const assignment = (rowKey: string) => state.assignments[rowKey]

  // A store setter merges an object into the record at its path, so a key left out would stay behind. `reconcile`
  // replaces the record instead, which is what removing an assignment needs.
  const setAssignments = (next: Record<string, string>) => setState("assignments", reconcile(next))

  const create = (name: string) =>
    setState("folders", (items) => [...items, { id: `${VIRTUAL_PROJECT_PREFIX}${uuid()}`, name }])

  const rename = (id: string, name: string) =>
    setState("folders", (items) => items.map((item) => (item.id === id ? { ...item, name } : item)))

  // Deleting a folder never touches a session: its rows merely lose the assignment and fall back to "No project".
  const remove = (id: string) => {
    setState("folders", (items) => items.filter((item) => item.id !== id))
    setAssignments(Object.fromEntries(Object.entries(state.assignments).filter(([, folderID]) => folderID !== id)))
  }

  const assign = (rowKey: string, folderID: string | undefined) => {
    const next = { ...state.assignments }

    if (folderID) next[rowKey] = folderID
    else delete next[rowKey]

    setAssignments(next)
  }

  const requestCreate = () =>
    dialog.show(() => <FolderNameDialog title={language.t("sidebar.virtual.create.title")} onSubmit={create} />)

  const requestRename = (target: VirtualProject) =>
    dialog.show(() => (
      <FolderNameDialog
        title={language.t("sidebar.virtual.rename.title")}
        initial={target.name}
        onSubmit={(name) => rename(target.id, name)}
      />
    ))

  const requestDelete = (target: VirtualProject) =>
    dialog.show(() => <DeleteFolderDialog name={target.name} onConfirm={() => remove(target.id)} />)

  return { enabled, folders, folder, assignment, assign, requestCreate, requestRename, requestDelete }
}

export type VirtualProjects = ReturnType<typeof createVirtualProjects>

/** The "Projects" section label above the folder groups, with the button that creates a folder. */
export function VirtualProjectsHeader(props: { projects: VirtualProjects }) {
  const language = useLanguage()

  return (
    <div
      data-slot="sidebar-virtual-projects-header"
      class="group/sidebar-group relative mt-2 flex h-7 min-w-0 shrink-0 items-center gap-1.5 ps-2 pe-1"
    >
      <span class="flex size-4 shrink-0 items-center justify-center">
        <Icon name="folder" class="text-v2-icon-icon-muted" />
      </span>
      <span class="min-w-0 flex-1 truncate text-[13px] leading-[var(--line-height-compact)] font-medium text-v2-text-text-muted">
        {language.t("sidebar.virtual.projects")}
      </span>
      <span class="relative flex size-5 shrink-0 items-center justify-center">
        <IconButton
          icon={<Icon name="plus" />}
          variant="ghost-muted"
          size="small"
          aria-label={language.t("sidebar.virtual.add")}
          onClick={() => props.projects.requestCreate()}
        />
      </span>
    </div>
  )
}

/** "Move to project": picks a folder, or clears the assignment so the session shows under "No project". */
export function VirtualProjectMenu(props: { projects: VirtualProjects; server: string; sessionID: string }) {
  const language = useLanguage()

  const rowKey = sessionRowKey(props.server, props.sessionID)

  // "No project" is a choice in the same radio group, so the menu marks the folder the session is in right now.
  const current = () => props.projects.assignment(rowKey) ?? OTHER_PROJECT

  return (
    <Menu.Sub>
      <Menu.SubTrigger>{language.t("sidebar.virtual.move")}</Menu.SubTrigger>
      <Menu.Portal>
        <Menu.SubContent class="w-max min-w-[172px] max-w-[280px]">
          <Menu.RadioGroup
            value={current()}
            onChange={(value) =>
              props.projects.assign(rowKey, value === OTHER_PROJECT ? undefined : value)
            }
          >
            <For each={props.projects.folders()}>
              {(folder) => (
                <Menu.RadioItem value={folder.id}>
                  <span class="min-w-0 truncate">{folder.name}</span>
                </Menu.RadioItem>
              )}
            </For>
            <Menu.Separator />
            <Menu.RadioItem value={OTHER_PROJECT}>{language.t("sidebar.virtual.other")}</Menu.RadioItem>
          </Menu.RadioGroup>
        </Menu.SubContent>
      </Menu.Portal>
    </Menu.Sub>
  )
}

function FolderNameDialog(props: { title: string; initial?: string; onSubmit: (name: string) => void }): JSX.Element {
  const language = useLanguage()

  const dialog = useDialog()

  const [name, setName] = createSignal(props.initial ?? "")

  const valid = () => name().trim().length > 0

  return (
    <Dialog fit>
      <DialogHeader hideClose>
        <DialogTitleGroup title={props.title} />
      </DialogHeader>
      <form
        class="contents"
        onSubmit={(event) => {
          event.preventDefault()

          if (!valid()) return
          props.onSubmit(name().trim())
          dialog.close()
        }}
      >
        <DialogBody class="px-4">
          <TextInput
            appearance="large"
            class="!w-full self-stretch"
            aria-label={language.t("sidebar.virtual.name")}
            placeholder={language.t("sidebar.virtual.name")}
            value={name()}
            autofocus
            autocomplete="off"
            onInput={(event) => setName(event.currentTarget.value)}
          />
        </DialogBody>
        <DialogFooter>
          <Button variant="ghost" onClick={() => dialog.close()}>
            {language.t("common.cancel")}
          </Button>
          <Button type="submit" variant="contrast" disabled={!valid()}>
            {language.t("common.save")}
          </Button>
        </DialogFooter>
      </form>
    </Dialog>
  )
}

function DeleteFolderDialog(props: { name: string; onConfirm: () => void }): JSX.Element {
  const language = useLanguage()

  const dialog = useDialog()

  return (
    <Dialog fit>
      <DialogHeader hideClose>
        <DialogTitleGroup
          title={language.t("sidebar.virtual.delete.title")}
          description={language.t("sidebar.virtual.delete.description", { name: props.name })}
        />
      </DialogHeader>
      <DialogFooter>
        <Button variant="ghost" autofocus onClick={() => dialog.close()}>
          {language.t("common.cancel")}
        </Button>
        <Button
          variant="danger"
          onClick={() => {
            dialog.close()
            props.onConfirm()
          }}
        >
          {language.t("sidebar.virtual.delete.button")}
        </Button>
      </DialogFooter>
    </Dialog>
  )
}
