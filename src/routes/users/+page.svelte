<script lang="ts">
  import type { PageData } from './$types';
  import * as Card from '$lib/components/ui/card';
  import * as Table from '$lib/components/ui/table';
  import { Button } from '$lib/components/ui/button';
  import { Input } from '$lib/components/ui/input';
  import { Label } from '$lib/components/ui/label';
  import * as Dialog from '$lib/components/ui/dialog';
  import { getApi } from '$lib/api';
  import { invalidateAll } from '$app/navigation';

  let { data }: { data: PageData } = $props();
  let dialogOpen = $state(false);
  let loading = $state(false);

  let branches = $derived(Array.isArray(data.branches) ? (data.branches as any[]) : []);
  let usersList = $derived(Array.isArray(data.usersList) ? (data.usersList as any[]) : []);

  let formData = $state({
    username: '',
    password: '',
    branchId: '',
    role: 'staff' as 'superadmin' | 'user' | 'staff'
  });

  let passwordDialogOpen = $state(false);
  let passwordLoading = $state(false);
  let passwordTarget = $state<{ id: number; username: string } | null>(null);
  let passwordForm = $state({
    password: '',
    confirmPassword: ''
  });

  async function submitUser(e: Event) {
    e.preventDefault();
    loading = true;
    const api = getApi(window.location.origin, data.csrfToken);
    
    // if branchId is empty string, we pass null
    const payloadBranchId = formData.branchId === '' ? null : Number(formData.branchId);
    const payloadRole = formData.branchId === '' ? 'superadmin' : formData.role;

    const { error } = await api.api.users.post({
      username: formData.username,
      password: formData.password,
      branchId: payloadBranchId,
      role: payloadRole
    } as any);
    
    loading = false;
    if (!error) {
      dialogOpen = false;
      invalidateAll();
      formData = { username: '', password: '', branchId: '', role: 'staff' };
    } else {
      alert(error.value || 'Gagal menambah pengguna');
    }
  }

  async function deleteUser(id: number) {
    if (!confirm('Hapus pengguna ini?')) return;
    const api = getApi(window.location.origin, data.csrfToken);
    const { error } = await api.api.users({ id }).delete();
    if (!error) {
      invalidateAll();
    } else {
      alert(error.value || 'Gagal menghapus pengguna');
    }
  }

  function openPasswordDialog(u: { id: number; username: string }) {
    passwordTarget = { id: u.id, username: u.username };
    passwordForm = { password: '', confirmPassword: '' };
    passwordDialogOpen = true;
  }

  async function submitPassword(e: Event) {
    e.preventDefault();
    if (!passwordTarget) return;
    if (passwordForm.password.length < 6) {
      alert('Password minimal 6 karakter');
      return;
    }
    if (passwordForm.password !== passwordForm.confirmPassword) {
      alert('Konfirmasi password tidak cocok');
      return;
    }

    passwordLoading = true;
    const api = getApi(window.location.origin, data.csrfToken);
    const { error } = await api.api.users({ id: passwordTarget.id }).password.put({
      password: passwordForm.password
    });
    passwordLoading = false;

    if (!error) {
      passwordDialogOpen = false;
      passwordTarget = null;
      passwordForm = { password: '', confirmPassword: '' };
      alert('Password berhasil diubah.');
    } else {
      alert((error as any).value || 'Gagal mengubah password pengguna');
    }
  }
</script>

<div class="max-w-5xl mx-auto space-y-8 p-6 pt-10">
  <div class="flex justify-between items-center mb-6">
    <h2 class="text-2xl font-bold tracking-tight">Manajemen Pengguna</h2>
    <Dialog.Root bind:open={dialogOpen}>
      <Dialog.Trigger>
        <Button>+ Baru</Button>
      </Dialog.Trigger>
      <Dialog.Content class="sm:max-w-[425px]">
        <Dialog.Header>
          <Dialog.Title>Pengguna Baru</Dialog.Title>
          <Dialog.Description>Buat akun kasir atau superadmin baru.</Dialog.Description>
        </Dialog.Header>
        <form onsubmit={submitUser} class="space-y-4 py-4">
          <div class="space-y-2">
            <Label for="username">Username</Label>
            <Input id="username" type="text" bind:value={formData.username} required placeholder="kasir_pusat" />
          </div>
          <div class="space-y-2">
            <Label for="password">Password</Label>
            <Input id="password" type="password" bind:value={formData.password} required placeholder="minimal 6 karakter" minlength={6} />
          </div>
          <div class="space-y-2">
            <Label for="branch">Akses Cabang</Label>
            <select id="branch" bind:value={formData.branchId} class="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background file:border-0 file:bg-transparent file:text-sm file:font-medium placeholder:text-muted-foreground focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2 disabled:cursor-not-allowed disabled:opacity-50">
              <option value="">-- Semua Cabang (Superadmin) --</option>
              {#each branches as branch}
                <option value={(branch as { id: number }).id.toString()}>
                  {(branch as { name: string }).name}
                  {#if (branch as { location: string | null }).location}
                    - {(branch as { location: string }).location}
                  {/if}
                </option>
              {/each}
            </select>
          </div>
          {#if formData.branchId !== ''}
            <div class="space-y-2">
              <Label for="role">Peran</Label>
              <select id="role" bind:value={formData.role} class="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background file:border-0 file:bg-transparent file:text-sm file:font-medium placeholder:text-muted-foreground focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2 disabled:cursor-not-allowed disabled:opacity-50">
                <option value="user">User (hanya input &amp; hapus transaksi sendiri, tanpa statistik)</option>
                <option value="staff">Staff (akses penuh dashboard, statistik &amp; edit/hapus)</option>
              </select>
            </div>
          {/if}
          <div class="flex justify-end pt-4">
            <Button type="submit" disabled={loading}>{loading ? 'Menyimpan...' : 'Simpan Pengguna'}</Button>
          </div>
        </form>
      </Dialog.Content>
    </Dialog.Root>
  </div>

  <Card.Root>
    <Card.Header>
      <Card.Title>Daftar Pengguna</Card.Title>
    </Card.Header>
    <Card.Content>
      <Table.Root>
        <Table.Header>
          <Table.Row>
            <Table.Head>ID</Table.Head>
            <Table.Head>Username</Table.Head>
            <Table.Head>Peran / Cabang</Table.Head>
            <Table.Head class="w-[160px]"></Table.Head>
          </Table.Row>
        </Table.Header>
        <Table.Body>
          {#each usersList as u}
            <Table.Row>
              <Table.Cell>{(u as { id: number }).id}</Table.Cell>
              <Table.Cell class="font-medium">{(u as { username: string }).username}</Table.Cell>
              <Table.Cell>
                {#if (u as { branchId: number | null }).branchId === null}
                  <span class="inline-flex items-center rounded-full px-2.5 py-0.5 text-xs font-semibold bg-purple-100 text-purple-800 dark:bg-purple-900 dark:text-purple-300">
                    Superadmin
                  </span>
                {:else}
                  <div class="flex flex-col gap-1">
                    <span class="inline-flex w-fit items-center rounded-full px-2.5 py-0.5 text-xs font-semibold {(u as { role?: string }).role === 'user' ? 'bg-amber-100 text-amber-800 dark:bg-amber-900 dark:text-amber-300' : 'bg-blue-100 text-blue-800 dark:bg-blue-900 dark:text-blue-300'}">
                      {(u as { role?: string }).role === 'user' ? 'User (terbatas)' : 'Staff'} · {(u as { branchName: string }).branchName || `Cabang ${(u as { branchId: number }).branchId}`}
                    </span>
                    {#if (u as { branchLocation: string }).branchLocation}
                      <span class="text-xs text-zinc-500">{(u as { branchLocation: string }).branchLocation}</span>
                    {/if}
                  </div>
                {/if}
              </Table.Cell>
              <Table.Cell>
                <div class="flex items-center justify-end gap-1">
                  <Button variant="ghost" size="sm" onclick={() => openPasswordDialog(u as { id: number; username: string })}>Ubah Password</Button>
                  {#if data.user?.id !== (u as { id: number }).id}
                    <Button variant="ghost" size="sm" class="text-red-600 hover:text-red-700 hover:bg-red-50 dark:hover:bg-red-950" onclick={() => deleteUser((u as { id: number }).id)}>Hapus</Button>
                  {/if}
                </div>
              </Table.Cell>
            </Table.Row>
          {/each}
        </Table.Body>
      </Table.Root>
    </Card.Content>
  </Card.Root>

  <Dialog.Root bind:open={passwordDialogOpen}>
    <Dialog.Content class="sm:max-w-[425px]">
      <Dialog.Header>
        <Dialog.Title>Ubah Password Pengguna</Dialog.Title>
        <Dialog.Description>
          {#if passwordTarget}
            Set password baru untuk <span class="font-medium text-foreground">{passwordTarget.username}</span>.
          {/if}
        </Dialog.Description>
      </Dialog.Header>
      <form onsubmit={submitPassword} class="space-y-4 py-4">
        <div class="space-y-2">
          <Label for="newPassword">Password Baru</Label>
          <Input id="newPassword" type="password" bind:value={passwordForm.password} required placeholder="minimal 6 karakter" minlength={6} />
        </div>
        <div class="space-y-2">
          <Label for="confirmNewPassword">Konfirmasi Password</Label>
          <Input id="confirmNewPassword" type="password" bind:value={passwordForm.confirmPassword} required placeholder="ulangi password baru" minlength={6} />
        </div>
        <div class="flex justify-end gap-2 pt-4">
          <Button type="button" variant="outline" onclick={() => (passwordDialogOpen = false)}>Batal</Button>
          <Button type="submit" disabled={passwordLoading}>{passwordLoading ? 'Menyimpan...' : 'Simpan Password'}</Button>
        </div>
      </form>
    </Dialog.Content>
  </Dialog.Root>
</div>
