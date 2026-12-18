ALTER TABLE `users` ADD `role` text NOT NULL DEFAULT 'user';
--> statement-breakpoint
UPDATE `users` SET `role` = 'superadmin' WHERE `branch_id` IS NULL;
