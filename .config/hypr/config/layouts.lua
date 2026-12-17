-- Page layout: up to 3 windows per page, like dwindle.
-- Windows 1-3 fill page 1, windows 4-6 fill page 2, and so on.
-- Only the page with the focused window is on screen.
-- Focus a window on another page to slide that page into view.
-- If a page exists to the left or right, a strip of it stays visible at
-- that screen edge, so you can see that there is more to scroll to.
--
-- Usage: general.layout = "lua:pages"
-- Keys:  SUPER + ALT + left / right   -> previous / next page
--        SUPER + SHIFT + arrows       -> move the window in the layout
--        SUPER + X                    -> toggle side-by-side or stacked split
--        SUPER + left mouse drag      -> drag a window onto a slot to swap
--        SUPER + right mouse drag     -> resize the split beside the grabbed edge
--
-- The layout keeps its own slot order per workspace. Hyprland still keeps
-- the target list in its own order, so do not use its order for slots.

-- page_slots has fixed cases for 1, 2 and 3 slots; change both together.
local WINDOWS_PER_PAGE = 3
local PAGE_PEEK = 8   -- tiny strip of a neighbor page; the rest is normal margin
local DRAG_WATCH_MS = 500 -- how long a Super + left click can start a drag
local RESIZE_TICK_MS = 16
local MIN_RATIO = 0.15
local MAX_RATIO = 0.85

-- Last visible page for each workspace when nothing tiled there is focused.
local lastPage = {}

-- key -> { order = slot order, ratios = page splits, geom = active page boxes }
local spaces = {}

-- A Super + left click on a pages workspace starts a short watch.
-- When a tiled window floats because it was grabbed, the watch turns into
-- a drag reservation for that window.
local dragWatch = nil
local drag = nil

-- Active Super + right click resize session, if any.
local resize = nil

local function get_space(key)
    local state = spaces[key]
    if not state then
        state = { order = {}, ratios = {}, geom = nil, boxes = {} }
        spaces[key] = state
    end
    return state
end

local function clamp(value, low, high)
    if value < low then
        return low
    elseif value > high then
        return high
    end
    return value
end

-- Sorted window addresses on a page. A split ratio belongs to this set.
local function page_signature(order, page)
    local first = (page - 1) * WINDOWS_PER_PAGE + 1
    local last = math.min(#order, first + WINDOWS_PER_PAGE - 1)
    local members = {}
    for i = first, last do
        members[#members + 1] = order[i]
    end
    table.sort(members)
    return table.concat(members, ",")
end

-- Page signatures for the whole order, so one recalculation sorts each page
-- only once.
local function page_signatures(order)
    local sigs = {}
    for page = 1, math.ceil(#order / WINDOWS_PER_PAGE) do
        sigs[page] = page_signature(order, page)
    end
    return sigs
end

-- True when every window now on a page was also on it before. A page that
-- loses a window keeps its split; a page that swaps or gains one resets.
local function members_subset(order, page, oldSignature)
    local old = {}
    for addr in oldSignature:gmatch("[^,]+") do
        old[addr] = true
    end
    local first = (page - 1) * WINDOWS_PER_PAGE + 1
    local last = math.min(#order, first + WINDOWS_PER_PAGE - 1)
    if last < first then
        return false
    end
    for i = first, last do
        if not old[order[i]] then
            return false
        end
    end
    return true
end

local function axis_from_area(area)
    if not area or area.h <= 0 or area.w <= 0 then
        return "h"
    end
    -- A tall monitor splits top and bottom first; a wide one splits left and right.
    if area.h > area.w then
        return "v"
    end
    return "h"
end

-- Dwindle-style defaults for a page: the outer split follows the monitor
-- shape, and the inner split uses the other direction.
local function default_axes(area)
    local root = axis_from_area(area)
    return { root = root, inner = root == "v" and "h" or "v" }
end

-- A page split has two nodes, each with its own axis and size. The root split
-- puts slot 1 against the other slots; the inner split puts slot 2 against
-- slot 3.
local function ratio_for(state, page, axes, adapt, signature)
    signature = signature or page_signature(state.order, page)
    local ratio = state.ratios[page]
    axes = axes or { root = "h", inner = "v" }
    if ratio and ratio.members ~= signature then
        if members_subset(state.order, page, ratio.members) then
            -- A window left the page: keep the custom splits.
            ratio.members = signature
        else
            ratio = nil
        end
    end
    if not ratio then
        ratio = {
            members = signature,
            root = { axis = axes.root, size = 0.5, manual = false },
            inner = { axis = axes.inner, size = 0.5, manual = false },
        }
        state.ratios[page] = ratio
    else
        -- An automatic axis follows the monitor shape. A choice made with
        -- togglesplit stays until the page window set changes.
        if adapt then
            if not ratio.root.manual and ratio.root.axis ~= axes.root then
                ratio.root.axis = axes.root
            end
            if not ratio.inner.manual and ratio.inner.axis ~= axes.inner then
                ratio.inner.axis = axes.inner
            end
        end
    end
    return ratio
end

local function ws_key(ws)
    if not ws then
        return nil
    end
    return tostring(ws.id) .. ":" .. tostring(ws.name)
end

local function workspace_key(targets)
    for _, target in ipairs(targets) do
        local window = target.window
        local key = window and ws_key(window.workspace)
        if key then
            return key
        end
    end
    return "unknown"
end

local function index_of(order, address)
    for i, addr in ipairs(order) do
        if addr == address then
            return i
        end
    end
    return nil
end

local function page_of(index)
    return math.floor((index - 1) / WINDOWS_PER_PAGE) + 1
end

local function remove_address(state, address)
    local order = state.order
    for i = #order, 1, -1 do
        if order[i] == address then
            table.remove(order, i)
        end
    end
end

-- Split one box along an axis. The size is the share of the first child.
local function split_box(box, axis, size, second)
    if axis == "v" then
        local firstH = box.h * size
        if second then
            return { x = box.x, y = box.y + firstH, w = box.w, h = box.h - firstH }
        end
        return { x = box.x, y = box.y, w = box.w, h = firstH }
    end
    local firstW = box.w * size
    if second then
        return { x = box.x + firstW, y = box.y, w = box.w - firstW, h = box.h }
    end
    return { x = box.x, y = box.y, w = firstW, h = box.h }
end

-- All slot boxes on a page, like a small dwindle tree:
--   root:  slot 1  |  inner: slot 2 / slot 3
local function page_slots(page, count, ratio)
    local slots = {}
    if count <= 1 then
        slots[1] = { x = page.x, y = page.y, w = page.w, h = page.h }
        return slots
    end
    local root = ratio and ratio.root or { axis = "h", size = 0.5 }
    local inner = ratio and ratio.inner or { axis = "v", size = 0.5 }
    local rest = split_box(page, root.axis, root.size, true)
    slots[1] = split_box(page, root.axis, root.size, false)
    if count == 2 then
        slots[2] = rest
    else
        slots[2] = split_box(rest, inner.axis, inner.size, false)
        slots[3] = split_box(rest, inner.axis, inner.size, true)
    end
    return slots
end

local function slot_box(page, slot, count, ratio)
    return page_slots(page, count, ratio)[slot]
end

-- Find the slot next to one slot in a direction, using the current boxes.
local function slot_neighbor(page, count, ratio, slot, dir)
    local slots = page_slots(page, count, ratio)
    local current = slots[slot]
    local cx = current.x + current.w / 2
    local cy = current.y + current.h / 2
    local best, bestAhead, bestSide = nil, math.huge, math.huge

    for i = 1, count do
        if i ~= slot then
            local box = slots[i]
            local bx = box.x + box.w / 2
            local by = box.y + box.h / 2
            -- Only slots that share a row or column count as neighbors.
            local overlapY = math.min(box.y + box.h, current.y + current.h) - math.max(box.y, current.y)
            local overlapX = math.min(box.x + box.w, current.x + current.w) - math.max(box.x, current.x)
            local ahead, side, ok
            if dir == "right" then
                ahead, side, ok = bx - cx, math.abs(by - cy), overlapY > 1 and bx > cx + 1
            elseif dir == "left" then
                ahead, side, ok = cx - bx, math.abs(by - cy), overlapY > 1 and bx < cx - 1
            elseif dir == "down" then
                ahead, side, ok = by - cy, math.abs(bx - cx), overlapX > 1 and by > cy + 1
            else
                ahead, side, ok = cy - by, math.abs(bx - cx), overlapX > 1 and by < cy - 1
            end
            if ok and (ahead < bestAhead
                or (ahead == bestAhead and (side < bestSide
                    or (side == bestSide and (not best or i < best))))) then
                best, bestAhead, bestSide = i, ahead, side
            end
        end
    end
    return best
end

local function target_map(targets)
    local map = {}
    for _, target in ipairs(targets) do
        local window = target.window
        if window then
            map[window.address] = target
        end
    end
    return map
end

-- Make sure all current tiled targets are in the slot order, and drop
-- closed windows. A slot reserved by a drag stays. Used by layout messages,
-- which can run before the next recalculate.
local function ensure_order(state, targets, key)
    local live = {}
    for _, target in ipairs(targets) do
        local addr = target.window and target.window.address
        if addr then
            live[addr] = true
        end
    end
    local kept, known = {}, {}
    for _, addr in ipairs(state.order) do
        local reserved = drag and drag.detached and drag.homeKey == key
            and drag.address == addr
        if live[addr] or reserved then
            kept[#kept + 1] = addr
            known[addr] = true
        end
    end
    for _, target in ipairs(targets) do
        local addr = target.window and target.window.address
        if addr and not known[addr] then
            kept[#kept + 1] = addr
            known[addr] = true
        end
    end
    state.order = kept
    return kept
end

local function active_index(ctx, state)
    local map = target_map(ctx.targets)
    for i, addr in ipairs(state.order) do
        local target = map[addr]
        local window = target and target.window
        if window and window.active then
            return i
        end
    end
    return nil
end

-- Find the order position of the slot at the cursor on the active page.
local function drop_index(state, cursor)
    local geom = state.geom
    if not geom or not cursor or #geom.slots == 0 then
        return nil
    end

    local bestSlot, bestDist = nil, math.huge
    for slot, box in ipairs(geom.slots) do
        local dx = math.max(box.x - cursor.x, 0, cursor.x - (box.x + box.w))
        local dy = math.max(box.y - cursor.y, 0, cursor.y - (box.y + box.h))
        local dist = dx * dx + dy * dy
        if dist < bestDist then
            bestSlot, bestDist = slot, dist
        end
    end

    if not bestSlot then
        return nil
    end
    return geom.pageStart + bestSlot - 1
end

local function point_in_box(point, box)
    return point.x >= box.x and point.x <= box.x + box.w
        and point.y >= box.y and point.y <= box.y + box.h
end

local function cancel_watch()
    if dragWatch and dragWatch.timer then
        dragWatch.timer:set_enabled(false)
    end
    dragWatch = nil
end

-- Turn a press watch into a drag reservation when a window under the press
-- pointer left the tiled list. Returns true if a reservation started.
-- Hyprland removes the target before it marks it floating, so use the
-- last placed box and the press position, not window.floating here.
local function attach_drag(key, state, present, must_be_floating)
    if drag or not dragWatch or dragWatch.key ~= key then
        return false
    end
    local press = dragWatch.cursor
    if not press then
        return false
    end
    for i, addr in ipairs(state.order) do
        if not present[addr] then
            local window = hl.get_window("address:" .. addr)
            local box = state.boxes[addr]
            if window and window.mapped and box and point_in_box(press, box)
                and (not must_be_floating or window.floating) then
                drag = {
                    address = addr,
                    homeKey = key,
                    page = page_of(i),
                    detached = true,
                }
                lastPage[key] = drag.page
                cancel_watch()
                return true
            end
        end
    end
    return false
end

local function clear_drag()
    if drag then
        local state = spaces[drag.homeKey]
        if state then
            remove_address(state, drag.address)
        end
        drag = nil
    end
end

local function start_drag_watch(key, cursor)
    cancel_watch()
    -- A new press means any older unfinished drag is stale.
    clear_drag()

    local watch = { key = key, cursor = cursor }
    watch.timer = hl.timer(function()
        if dragWatch ~= watch then
            return
        end
        -- A workspace with one tiled window can float it without a
        -- recalculate that sees other targets. If the press window is still
        -- floating now, keep its slot as a drag reservation.
        if not drag then
            local state = spaces[watch.key]
            if state then
                attach_drag(watch.key, state, {}, true)
            end
        end
        if dragWatch == watch then
            dragWatch = nil
        end
    end, { timeout = DRAG_WATCH_MS, type = "oneshot" })
    dragWatch = watch
end

local function stop_resize()
    if resize and resize.timer then
        resize.timer:set_enabled(false)
    end
    resize = nil
end

-- Drop all layout memory for one workspace.
local function drop_workspace(key)
    spaces[key] = nil
    lastPage[key] = nil
    if dragWatch and dragWatch.key == key then
        cancel_watch()
    end
    if drag and drag.homeKey == key then
        drag = nil
    end
    if resize and resize.key == key then
        stop_resize()
    end
end

-- True when the cursor is in the half of a box next to one edge on a split
-- line. Only that half starts a resize for the split.
local function edge_grab(box, cursor, axis, line)
    if axis == "h" then
        local cx = box.x + box.w / 2
        if math.abs(box.x - line) <= 1 then
            return cursor.x < cx
        elseif math.abs(box.x + box.w - line) <= 1 then
            return cursor.x >= cx
        end
    else
        local cy = box.y + box.h / 2
        if math.abs(box.y - line) <= 1 then
            return cursor.y < cy
        elseif math.abs(box.y + box.h - line) <= 1 then
            return cursor.y >= cy
        end
    end
    return false
end

local function split_line(box, axis, size)
    if axis == "h" then
        return box.x + box.w * size
    end
    return box.y + box.h * size
end

-- Start a resize for the active window. Like dwindle smart resizing, only
-- the edge-adjacent half of the window starts a split resize.
local function start_resize(ctx, key, state, order)
    stop_resize()
    local index = active_index(ctx, state)
    if not index then
        return
    end

    local addr = order[index]
    local window = hl.get_window("address:" .. addr)
    local cursor = hl.get_cursor_pos()
    local geom = state.geom
    if not window or window.floating or not window.mapped or not cursor
        or not state.boxes[addr] or not geom or not geom.page then
        return
    end

    local page = page_of(index)
    local pageStart = (page - 1) * WINDOWS_PER_PAGE + 1
    local count = math.min(WINDOWS_PER_PAGE, #order - pageStart + 1)
    if count < 2 or geom.page.w <= 0 or geom.page.h <= 0 then
        return
    end

    local slot = (index - 1) % WINDOWS_PER_PAGE + 1
    local pageBox = geom.page
    local ratio = ratio_for(state, page, default_axes(pageBox))
    local box = page_slots(pageBox, count, ratio)[slot]
    if not box then
        return
    end
    local rootDo = edge_grab(box, cursor, ratio.root.axis,
        split_line(pageBox, ratio.root.axis, ratio.root.size))
    local innerDo = false
    local rest = split_box(pageBox, ratio.root.axis, ratio.root.size, true)
    if count >= 3 then
        innerDo = edge_grab(box, cursor, ratio.inner.axis,
            split_line(rest, ratio.inner.axis, ratio.inner.size))
    end
    if not rootDo and not innerDo then
        return
    end
    local session
    session = {
        key = key,
        address = addr,
        page = page,
        members = page_signature(order, page),
        startX = cursor.x,
        startY = cursor.y,
        lastX = cursor.x,
        lastY = cursor.y,
        rootDo = rootDo,
        innerDo = innerDo,
        rootAxis = ratio.root.axis,
        innerAxis = ratio.inner.axis,
        rootSize = ratio.root.size,
        innerSize = ratio.inner.size,
        rootBase = ratio.root.axis == "h" and pageBox.w or pageBox.h,
        innerBase = ratio.inner.axis == "h" and rest.w or rest.h,
    }
    session.timer = hl.timer(function()
        if resize ~= session then
            return
        end
        local live = hl.get_window("address:" .. session.address)
        if not live or not live.mapped then
            stop_resize()
            return
        end
        local cursor = hl.get_cursor_pos()
        if not cursor or (cursor.x == session.lastX and cursor.y == session.lastY) then
            return
        end
        session.lastX, session.lastY = cursor.x, cursor.y
        hl.dispatch(hl.dsp.layout("resize tick"))
    end, { timeout = RESIZE_TICK_MS, type = "repeat" })
    resize = session
end

local function tick_resize(key, state)
    if not resize then
        return
    end
    if resize.key ~= key then
        stop_resize()
        return
    end

    local window = hl.get_window("address:" .. resize.address)
    local cursor = hl.get_cursor_pos()
    if not state or not window or not window.mapped or not cursor
        or not index_of(state.order, resize.address) then
        stop_resize()
        return
    end

    if page_signature(state.order, resize.page) ~= resize.members then
        stop_resize()
        return
    end
    local ratio = ratio_for(state, resize.page, nil, false, resize.members)
    if ratio.root.axis ~= resize.rootAxis or ratio.inner.axis ~= resize.innerAxis then
        stop_resize()
        return
    end
    if resize.rootDo then
        local delta = resize.rootAxis == "h" and (cursor.x - resize.startX) or (cursor.y - resize.startY)
        ratio.root.size = clamp(resize.rootSize + delta / resize.rootBase, MIN_RATIO, MAX_RATIO)
    end
    if resize.innerDo then
        local delta = resize.innerAxis == "h" and (cursor.x - resize.startX) or (cursor.y - resize.startY)
        ratio.inner.size = clamp(resize.innerSize + delta / resize.innerBase, MIN_RATIO, MAX_RATIO)
    end
end

local function focus_window_by_address(targets, address)
    if not address then
        return false
    end
    for _, target in ipairs(targets) do
        local window = target.window
        if window and window.address == address then
            hl.dispatch(hl.dsp.focus({ window = "address:" .. address }))
            return true
        end
    end
    return false
end

hl.layout.register("pages", {
    recalculate = function(ctx)
        local targets = ctx.targets
        if #targets == 0 then
            -- No tiled targets here. The only tiled window may be under a
            -- drag press. Reserve its slot before cleanup checks the state.
            if not drag and dragWatch then
                local watchState = spaces[dragWatch.key]
                if watchState then
                    attach_drag(dragWatch.key, watchState, {})
                end
            end
            -- Remove state for workspaces that have no live tiled window
            -- and no drag reservation.
            local live = {}
            for _, win in ipairs(hl.get_windows()) do
                if win.mapped and not win.floating and win.workspace then
                    live[ws_key(win.workspace)] = true
                end
            end
            for key in pairs(spaces) do
                local watched = dragWatch and dragWatch.key == key
                if not live[key] and not (drag and drag.homeKey == key) and not watched then
                    drop_workspace(key)
                end
            end
            return
        end

        local area = ctx.area
        local key = workspace_key(targets)
        local state = get_space(key)
        local order = state.order
        local present = target_map(targets)

        -- A window that just left the tiled list and was under the press
        -- pointer is the one being dragged. Reserve its slot.
        local attachedNow = attach_drag(key, state, present)

        -- If the dragged window has been tiled again, drop it into the slot
        -- under the cursor. The other window in that slot takes its old place.
        if drag and drag.detached and present[drag.address] then
            local addr = drag.address
            if drag.homeKey == key then
                local oldIndex = index_of(order, addr)
                local newIndex = drop_index(state, hl.get_cursor_pos())
                if oldIndex and newIndex and newIndex >= 1 and newIndex <= #order
                    and newIndex ~= oldIndex and page_of(newIndex) == drag.page then
                    order[oldIndex], order[newIndex] = order[newIndex], order[oldIndex]
                end
            else
                local oldState = spaces[drag.homeKey]
                if oldState then
                    remove_address(oldState, addr)
                end
                order[#order + 1] = addr
            end
            drag = nil
        end

        -- A reserved slot whose window is gone (closed, or no longer
        -- floating) is stale. Release it. Skip this on the recalculation
        -- that has just reserved the slot: Hyprland marks the grabbed window
        -- floating only after this recalculation.
        if not attachedNow and drag and drag.detached and drag.homeKey == key and not present[drag.address] then
            local window = hl.get_window("address:" .. drag.address)
            if not window or not window.mapped or not window.floating
                or ws_key(window.workspace) ~= drag.homeKey then
                drag = nil
            end
        end

        -- Keep slots for tiled windows and for the window being dragged.
        local kept = {}
        for i, addr in ipairs(order) do
            if present[addr] or (drag and drag.detached and drag.homeKey == key and drag.address == addr) then
                kept[#kept + 1] = addr
            end
        end
        state.order = kept
        order = kept
        -- New windows go to the end of the last page.
        local known = {}
        for _, addr in ipairs(order) do
            known[addr] = true
        end
        for _, target in ipairs(targets) do
            local addr = target.window and target.window.address
            if addr and not known[addr] then
                order[#order + 1] = addr
                known[addr] = true
            end
        end

        -- Drop boxes for windows that are no longer in the order.
        for addr in pairs(state.boxes) do
            if not known[addr] then
                state.boxes[addr] = nil
            end
        end

        -- A page that loses a window keeps its split. A page with no windows
        -- left, or with a swapped or added window, starts again with default
        -- splits. Ratios do not outlive their windows.
        state.order = order
        local sigs = page_signatures(order)
        for page, ratio in pairs(state.ratios) do
            local sig = sigs[page] or ""
            if sig == "" or (sig ~= ratio.members and not members_subset(order, page, ratio.members)) then
                state.ratios[page] = nil
            else
                ratio.members = sig
            end
        end

        if #order == 0 then
            state.geom = nil
            return
        end

        local pageCount = math.ceil(#order / WINDOWS_PER_PAGE)
        local active = active_index(ctx, state)
        if active then
            active = page_of(active)
            lastPage[key] = active
        else
            active = lastPage[key] or (drag and drag.page) or 1
        end
        active = math.max(1, math.min(active, pageCount))
        if resize and resize.key == key and resize.page <= pageCount then
            active = resize.page
            lastPage[key] = active
        end

        -- A neighbor page sits just past the work area. With PAGE_PEEK, the
        -- native screen margin shows a small strip without taking width from
        -- the active page or adding a gap between pages.
        local hasLeft = active > 1
        local hasRight = active < pageCount
        local leftPeek = hasLeft and PAGE_PEEK or 0
        local rightPeek = hasRight and PAGE_PEEK or 0

        local page = {
            x = area.x + leftPeek,
            y = area.y,
            w = area.w - leftPeek - rightPeek,
            h = area.h,
        }
        local axes = default_axes(page)
        local stride = page.w

        for i, addr in ipairs(order) do
            local target = present[addr]
            if target then
                local targetPage = page_of(i)
                local slot = (i - 1) % WINDOWS_PER_PAGE + 1
                local pageStart = (targetPage - 1) * WINDOWS_PER_PAGE + 1
                local count = math.min(WINDOWS_PER_PAGE, #order - pageStart + 1)
                local box = slot_box(page, slot, count,
                    ratio_for(state, targetPage, axes, true, sigs[targetPage]))
                box.x = box.x + (targetPage - active) * stride
                target:place(box)
                state.boxes[addr] = box
            end
        end

        -- Remember the active page slot boxes for drag-and-drop hit testing.
        local activeStart = (active - 1) * WINDOWS_PER_PAGE + 1
        local activeCount = math.min(WINDOWS_PER_PAGE, #order - activeStart + 1)
        local activeRatio = ratio_for(state, active, axes, true, sigs[active])
        state.geom = {
            pageStart = activeStart,
            slots = page_slots(page, activeCount, activeRatio),
            page = page,
        }
    end,

    layout_msg = function(ctx, msg)
        local targets = ctx.targets

        if msg == "refresh" then
            return true
        end

        if msg == "drag begin" then
            start_drag_watch(workspace_key(targets), hl.get_cursor_pos())
            return true
        end

        if #targets == 0 then
            return true
        end

        local command, arg = msg:match("^(%S+)%s*(.*)$")

        local key = workspace_key(targets)
        local state = get_space(key)
        local order = ensure_order(state, targets, key)
        local present = target_map(targets)

        if command == "togglesplit" then
            local index = active_index(ctx, state)
            if not index then
                return true
            end
            local page = page_of(index)
            local slot = (index - 1) % WINDOWS_PER_PAGE + 1
            local pageStart = (page - 1) * WINDOWS_PER_PAGE + 1
            local count = math.min(WINDOWS_PER_PAGE, #order - pageStart + 1)
            if count < 2 then
                return true
            end
            local ratio = ratio_for(state, page, default_axes(state.geom and state.geom.page))
            -- Like dwindle: toggle the split of the focused window's parent.
            -- Slot 1 sits in the root split; slots 2 and 3 share the inner one.
            local split = (count == 2 or slot == 1) and ratio.root or ratio.inner
            split.axis = split.axis == "v" and "h" or "v"
            split.manual = true
            return true
        end

        if command == "resize" then
            if arg == "begin" then
                start_resize(ctx, key, state, order)
            elseif arg == "end" then
                stop_resize()
            elseif arg == "tick" then
                tick_resize(key, state)
            end
            return true
        end

        if command == "page" then
            local delta = (arg == "prev" or arg == "-1" or arg == "left") and -1 or 1
            local index = active_index(ctx, state)
            if not index then
                return true
            end

            local pageCount = math.ceil(#order / WINDOWS_PER_PAGE)
            local targetPage = page_of(index) + delta
            if targetPage < 1 or targetPage > pageCount then
                return true
            end

            local pageStart = (targetPage - 1) * WINDOWS_PER_PAGE + 1
            local pageEnd = math.min(#order, pageStart + WINDOWS_PER_PAGE - 1)
            for i = pageStart, pageEnd do
                if focus_window_by_address(targets, order[i]) then
                    break
                end
            end
            return true
        end

        if command == "focus" then
            local dir = arg
            if dir == "prev" then
                dir = "left"
            elseif dir == "next" then
                dir = "right"
            end

            local index = active_index(ctx, state)
            if not index then
                return true
            end

            local page = page_of(index)
            local slot = (index - 1) % WINDOWS_PER_PAGE + 1
            local pageStart = (page - 1) * WINDOWS_PER_PAGE + 1
            local count = math.min(WINDOWS_PER_PAGE, #order - pageStart + 1)
            local pageCount = math.ceil(#order / WINDOWS_PER_PAGE)
            local ratio = ratio_for(state, page, default_axes(state.geom and state.geom.page))
            local nextPage, nextSlot = page, slot_neighbor(state.geom and state.geom.page or { x = 0, y = 0, w = 1, h = 1 }, count, ratio, slot, dir) or slot

            if nextSlot == slot and (dir == "right" or dir == "left") then
                if dir == "right" and page < pageCount then
                    nextPage, nextSlot = page + 1, 1
                elseif dir == "left" and page > 1 then
                    nextPage = page - 1
                    local prevStart = (nextPage - 1) * WINDOWS_PER_PAGE + 1
                    nextSlot = math.min(WINDOWS_PER_PAGE, #order - prevStart + 1)
                end
            end

            if nextPage ~= page or nextSlot ~= slot then
                local nextIndex = (nextPage - 1) * WINDOWS_PER_PAGE + nextSlot
                if focus_window_by_address(targets, order[nextIndex]) then
                    return true
                end
                -- The slot is reserved by a floating window. Stay here.
                return true
            end

            -- No page move in that direction. Let Hyprland pick (e.g. other monitor).
            hl.dispatch(hl.dsp.focus({ direction = dir }))
            return true
        end

        if command == "move" then
            local dir = arg
            local index = active_index(ctx, state)
            if not index then
                return true
            end

            local page = page_of(index)
            local slot = (index - 1) % WINDOWS_PER_PAGE + 1
            local pageStart = (page - 1) * WINDOWS_PER_PAGE + 1
            local count = math.min(WINDOWS_PER_PAGE, #order - pageStart + 1)
            local pageCount = math.ceil(#order / WINDOWS_PER_PAGE)
            local ratio = ratio_for(state, page, default_axes(state.geom and state.geom.page))
            local neighbor = slot_neighbor(state.geom and state.geom.page or { x = 0, y = 0, w = 1, h = 1 }, count, ratio, slot, dir)
            local partnerIndex = neighbor and (pageStart + neighbor - 1) or nil

            -- No slot in that direction on this page: swap with the page in
            -- that direction.
            if not partnerIndex then
                if dir == "right" and page < pageCount then
                    partnerIndex = pageStart + WINDOWS_PER_PAGE
                elseif dir == "left" and page > 1 then
                    partnerIndex = pageStart - 1
                end
            end

            if partnerIndex and partnerIndex >= 1 and partnerIndex <= #order
                and present[order[partnerIndex]] then
                order[index], order[partnerIndex] = order[partnerIndex], order[index]
                lastPage[key] = page_of(partnerIndex)
            end
            return true
        end

        return "pages: expected refresh, togglesplit, page prev/next, focus left/right/up/down, move left/right/up/down, resize begin/end/tick, or drag begin"
    end,
})

-- Moving focus to a window on another page must slide that page in.
-- A layout message makes Hyprland run recalculate again with fresh focus.
local function is_pages_layout(window)
    local layout = window and window.layout
    return layout ~= nil and layout.name == "lua:pages"
end

-- Focus a window on the page that was active before an unmap.
-- Hyprland picks a focus candidate from its own target list after a close,
-- which can be on another page. Keep focus on the same page when we can.
local function focus_after_unmap(window)
    local ws = window and window.workspace
    if not ws then
        return false
    end
    local key = tostring(ws.id) .. ":" .. tostring(ws.name)
    local state = spaces[key]
    if not state or #state.order == 0 then
        return false
    end
    local page = lastPage[key] or 1
    local pageCount = math.ceil(#state.order / WINDOWS_PER_PAGE)
    page = math.max(1, math.min(page, pageCount))
    local first = (page - 1) * WINDOWS_PER_PAGE + 1
    local last = math.min(#state.order, first + WINDOWS_PER_PAGE - 1)
    for i = first, last do
        local live = hl.get_window("address:" .. state.order[i])
        if live and live.mapped and not live.floating
            and live.workspace and live.workspace.id == ws.id then
            if live.address ~= window.address then
                hl.dispatch(hl.dsp.focus({ window = "address:" .. live.address }))
                return true
            end
        end
    end
    return false
end

hl.on("workspace.removed", function(ws)
    local key = ws_key(ws)
    if key then
        drop_workspace(key)
    end
end)

-- A dragged window that goes to another workspace gives its slot back.
hl.on("window.move_to_workspace", function(window, ws)
    if drag and drag.detached and drag.address == window.address then
        local key = ws_key(ws)
        if key and key ~= drag.homeKey then
            local homeKey = drag.homeKey
            local state = spaces[homeKey]
            if state then
                remove_address(state, drag.address)
            end
            drag = nil
            -- Only the active workspace can be recalculated now. A hidden
            -- workspace updates when it is shown again.
            if ws_key(hl.get_active_workspace()) == homeKey then
                hl.dispatch(hl.dsp.layout("refresh"))
            end
        end
    end
end)

hl.on("window.active", function(window, reason)
    if is_pages_layout(window) then
        -- Reason bits 13 and 14: focus moved because a window unmapped.
        local unmap = (reason ~= nil) and (math.floor(reason / 8192) % 2 == 1
            or math.floor(reason / 16384) % 2 == 1)
        if unmap and focus_after_unmap(window) then
            return
        end
        hl.dispatch(hl.dsp.layout("refresh"))
    end
end)
